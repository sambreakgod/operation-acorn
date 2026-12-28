extends RefCounted
# Decisions use observed enemies, last sound contacts and local supplies.
var role=""
var magazine=0
var reload_left=0.0
var next_flank=0.0
var flank_time=0.0
var flank=Vector3.ZERO
var ignored={}
var destination=null
var last_distance=INF
var stalled=0.0
var leaving=false
var burst=0
var cover_delay=0.0
var treated=0.0
var reaction=0.0
var search_point=null
var search_delay=0.0
var search_side=1
var hit_recently=false

# Give the player a chance to dodge once per new contact.
# A switch back to another bot must use that mode's normal reaction time.
func contact(u,previous):
	if u.target!=previous:
		reaction=0.0
		if u.raid.relaxed and u.target==u.raid.player: reaction=.65
		elif u.raid.rescue: reaction=.2 if role in ["Hunter","Ambusher"] else .32
	if not u.raid.rescue: return
	search_point=null
	if u.target!=previous:
		flank_time=0
		next_flank=.35
	if role=="Skittish" and u.target==u.raid.player: u.retreat=2.6

func alert(u):
	search_delay=0.0
	search_point=null
	search_side=u.strafe
	flank_time=0.0

# Sample the local floor rather than the outdoor height map. A ledge or
# wall cutting through the route invalidates it even if the end is clear.
func reachable(u,point):
	var ground=u.raid.ray(point+Vector3.UP*1.25,point-Vector3.UP*1.5)
	if not ground or ground.normal.y<.78: return null
	var end=ground.position
	if u.raid.blocked(u.center(),end+Vector3.UP*u.mid): return null
	var half=u.position.lerp(end,.5)
	if not u.raid.ray(half+Vector3.UP,half-Vector3.UP*1.5): return null
	return end

# Look around the *remembered* point. Never read the hidden target here.
# If a trunk splits the path, try the near corner with a view past it.
func investigate(u):
	if search_delay>0 or u.shelter>0 or u.retreat>0: return
	search_delay=.95
	search_point=null
	var offset=(u.goal-u.position).slide(Vector3.UP)
	var distance=offset.length()
	if distance>2 and not u.raid.blocked(u.center(),u.goal+Vector3.UP*.74): return
	var forward=offset.normalized() if distance>1 else -u.basis.z
	var across=forward.cross(Vector3.UP)*search_side
	var length=4.2 if role=="Hunter" else 2.9
	for side in [1,-1]:
		var point=reachable(u,u.position+across*side*length+forward*minf(1.2,distance*.2))
		if point==null: continue
		search_point=point
		if not u.raid.blocked(point+Vector3.UP,u.goal+Vector3.UP*.74): break
	search_side*=-1

func spacing(u):
	if role=="Ambusher" and u.weapon!="Scatter": return 13.0
	if u.weapon=="Scatter": return 4.5
	return 11.5 if u.weapon=="Rifle" else 8.0

# Sample walkable lateral routes from the last observed threat. A ray from
# the threat must hit cover, while the route to that cover must stay clear.
func seek_cover(u):
	if cover_delay>0: return
	cover_delay=1.6
	var away=(u.position-u.goal).slide(Vector3.UP).normalized()
	var best=INF
	for angle in [1.57,-1.57,.89,-.89,0.0]:
		var dir=away.rotated(Vector3.UP,angle*u.strafe)
		for length in [3.1,5.9,8.0]:
			if length>=best: break
			var point=u.position+dir*length
			var floor_hit=u.raid.ray(point+Vector3.UP*1.25,point+Vector3.DOWN*1.4)
			if not floor_hit or floor_hit.normal.y<.8: continue
			point=floor_hit.position
			if u.raid.blocked(u.center(),point+Vector3.UP*u.mid): break
			if not u.raid.blocked(point+Vector3.UP*1.23,u.goal+Vector3.UP*1.15): continue
			if u.test_move(u.global_transform,(point-u.position).slide(Vector3.UP)): continue
			u.cover=point
			best=length
	if best<INF:
		u.shelter=3.5 if u.hp<39 else 2.1
		flank_time=0

func defend(u):
	var under_fire=hit_recently
	hit_recently=false
	if not u.seen: return
	var empty=not u.gear.has(Catalog.GUNS[u.weapon].ammo)
	var hurt=u.hp<39 and (u.raid.rescue or u.gear.has("Medkit") or u.gear.has("Bandage"))
	if u.shelter>0 and u.position.distance_to(u.cover)<.8:
		# A flanker found our hiding spot.
		u.shelter=0
		cover_delay=0
	if hurt or empty: u.retreat=2.6
	if magazine==0 and not empty and reload_left<=0: shoot(u)
	if u.shelter<=0 and (under_fire or hurt or empty or reload_left>0): seek_cover(u)


func tick(unit,dt):
	cover_delay-=dt
	reaction-=dt
	search_delay-=dt
	if unit.seen or unit.stagger>0:
		treated=0
	elif unit.hp<39 and (unit.gear.has("Medkit") or unit.gear.has("Bandage")):
		treated+=dt
		if treated>=1.4:
			var aid="Medkit" if unit.gear.has("Medkit") else "Bandage"
			Catalog.add(unit.gear,aid,-1)
			unit.hp=mini(unit.cfg[0],unit.hp+Catalog.MEDS[aid])
			unit.retreat=0
			unit.shelter=0
			treated=0
			unit.strafe*=-1
			next_flank=0
	next_flank-=dt
	flank_time-=dt
	if reload_left>0:
		reload_left-=dt
		if reload_left<=0:
			var w=Catalog.GUNS[unit.weapon]
			magazine=mini(w.mag,unit.gear.get(w.ammo,0))
	if leaving and not unit.seen and unit.memory<=0 and is_instance_valid(destination) and unit.position.distance_to(destination.position)<3.8:
		var raid=unit.raid
		if raid.rescue:
			var i=raid.forest.beacons.find(destination)
			if i<0: return
			if raid.clock.beacon==i:
				if raid.rescue.arrival_window or raid.clock.elapsed+dt>=raid.clock.arrival:
					unit.dead=true
					unit.queue_free()
				return
			if i<3 and raid.rescue.available(raid,i) and raid.clock.call_bird(i):
				raid.bird=preload("res://scenes/bird.tscn").instantiate()
				raid.add_child(raid.bird)
				raid.bird.rotation.y=PI
				raid.rescue.called(raid,i)
				raid.sound.at("call",destination.position)
				raid.message("Rival pickup   •   Join them at "+raid.vaults.calls[i])
			return
		unit.exit_time+=dt
		if unit.exit_time>=30:
			unit.dead=true
			unit.queue_free()
	else: unit.exit_time=0

func scavenge(u):
	var raid=u.raid
	var ammo=Catalog.GUNS[u.weapon].ammo
	leaving=u.gear.get("Acorns",0)>=24 or not u.gear.has(ammo) or raid.clock.elapsed>raid.clock.duration-140
	for id in Catalog.PLANS:
		if u.gear.has(id): leaving=true
	if role=="Skittish" and u.hp<60: leaving=true
	# Search has expired. Even a Hunter needs a fresh sighting or noise.
	if raid.rescue:
		search_point=null
		u.goal=u.position
	if role=="Ambusher" and not leaving and raid.clock.elapsed>30:
		u.goal=raid.forest.beacons[2].position+Vector3(6,0,-4)
		return
	var best=INF
	var choice=null
	for entry in (raid.forest.beacons if leaving else raid.forest.caches):
		var obj=entry if leaving else entry.object
		if leaving and raid.rescue:
			var i=raid.forest.beacons.find(obj)
			if i>=3 or (not raid.rescue.available(raid,i) and i!=raid.clock.beacon): continue
		var d=u.position.distance_to(obj.position)
		var score=d
		if not leaving:
			if role=="Vault hunter" and entry.place=="Alarm lockbox": score-=22
			if entry.has("treasure") or entry.get("vault",false): continue
			if ignored.get(obj.get_instance_id(),0)>raid.clock.elapsed or absf(obj.position.y-u.position.y)>4: continue
			if d<1.8 and raid.can_loot(u.center(),obj):
				if raid.take_all(entry,u.gear) and not entry.drop:
					raid.audio_cues.emit_at("crate",obj.position+Vector3.UP*.94,"crate",.85)
				destination=null
				return
			if d<18 and raid.can_loot(u.center(),obj):
				if entry.items.has(ammo): score-=3
				if entry.items.has("Medkit") and u.hp<70: score-=4
				if entry.place=="Alarm lockbox": score-=6
		if score<best:
			choice=obj
			best=score
	if not choice: return
	if not is_instance_valid(destination) or destination!=choice:
		stalled=0
		last_distance=INF
	destination=choice
	u.goal=choice.position
	var distance=u.position.distance_to(u.goal)
	if not leaving:
		if distance<last_distance-.45:
			last_distance=distance
			stalled=0
		else: stalled+=.24
		if stalled>3:
			ignored[choice.get_instance_id()]=raid.clock.elapsed+42
			destination=null

func plan_flank(u):
	if next_flank>0 or u.retreat>0 or u.shelter>0 or reload_left>0: return
	next_flank=randf_range(2.3,4.2)
	var toward=(u.goal-u.position).slide(Vector3.UP)
	if toward.length()<4 or toward.length()>19: return
	var right=toward.normalized().cross(Vector3.UP)
	var best=INF
	for sign_ in [u.strafe,-u.strafe]:
		var spot=u.position+right*sign_*4.6+toward*.15
		if u.raid.rescue:
			spot=reachable(u,spot)
			if spot==null: continue
		else:
			spot=Oakwood.at(Oakwood.flat(spot))
			if absf(spot.y-u.position.y)>2: continue
			if u.raid.blocked(u.center(),spot+Vector3.UP): continue
		if u.raid.blocked(spot+Vector3.UP,u.goal+Vector3.UP*.75): continue
		# Avoid running into another rival. Don't infer their presence
		# behind cover when choosing a side.
		var score=0
		for other in u.raid.rivals:
			if other==u or not is_instance_valid(other) or other.dead: continue
			if other.position.distance_to(spot)<3 and not u.raid.blocked(u.center(),other.center()): score+=1
		if score<best:
			best=score
			flank=spot
			flank_time=1.18
			u.strafe=sign_

func shoot(u):
	var w=Catalog.GUNS[u.weapon]
	if magazine==0:
		if reload_left<=0:
			reload_left=w.reload
			u.raid.audio_cues.emit_at("reload",u.center(),"reload",.7)
		return
	if u.cooldown>0 or reaction>0: return
	# A target may have ducked into a berry bush between perception ticks.
	if u.target==u.raid.player and u.raid.stealth.unseen(u.target,u,u.position.distance_to(u.target.position)): return
	var origin=u.center()+Vector3.UP*.21
	var mark=u.target.position+Vector3.UP*.68
	if u.raid.blocked(origin,mark): return
	var lead=u.target.velocity.slide(Vector3.UP).limit_length(7)*minf(.18,origin.distance_to(mark)/w.speed)*.62
	var spread=.114 if u.weapon=="Scatter" else .07
	if u.raid.relaxed and u.target==u.raid.player: spread*=1.3
	u.raid.volley(u,origin,mark+lead,w,spread)
	Catalog.add(u.gear,w.ammo,-1)
	magazine-=1
	if u.weapon=="Rifle" and burst==0:
		burst=1
		u.cooldown=.18
	else:
		burst=0
		u.cooldown=randf_range(.94,1.62)/u.aggression
	u.visual.kick=1
	u.raid.audio_cues.emit_at("shot",origin,u.weapon,1.0)
