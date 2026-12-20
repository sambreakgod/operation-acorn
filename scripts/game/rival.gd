extends RefCounted
# Decisions use observed enemies, last sound contacts and local supplies.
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

func tick(unit,dt):
	next_flank-=dt
	flank_time-=dt
	if reload_left>0:
		reload_left-=dt
		if reload_left<=0:
			var w=Catalog.GUNS[unit.weapon]
			magazine=mini(w.mag,unit.gear.get(w.ammo,0))
	if leaving and not unit.seen and unit.memory<=0 and is_instance_valid(destination) and unit.position.distance_to(destination.position)<3.8:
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
	var best=INF
	var choice=null
	for entry in (raid.forest.beacons if leaving else raid.forest.caches):
		var obj=entry if leaving else entry.object
		var d=u.position.distance_to(obj.position)
		var score=d
		if not leaving:
			if ignored.get(obj.get_instance_id(),0)>raid.clock.elapsed or absf(obj.position.y-u.position.y)>4: continue
			if d<1.8 and raid.can_loot(u.center(),obj):
				raid.take_all(entry,u.gear)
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
	if next_flank>0 or u.retreat>0: return
	next_flank=randf_range(2.3,4.2)
	var toward=(u.goal-u.position).slide(Vector3.UP)
	if toward.length()<4 or toward.length()>19: return
	var right=toward.normalized().cross(Vector3.UP)
	for sign_ in [u.strafe,-u.strafe]:
		var spot=u.position+right*sign_*4.6+toward*.15
		spot=Oakwood.at(Oakwood.flat(spot))
		if absf(spot.y-u.position.y)>2: continue
		if u.raid.blocked(u.center(),spot+Vector3.UP): continue
		if u.raid.blocked(spot+Vector3.UP,u.goal+Vector3.UP*.75): continue
		flank=spot
		flank_time=1.18
		u.strafe=sign_
		break

func shoot(u):
	var w=Catalog.GUNS[u.weapon]
	if magazine==0:
		if reload_left<=0:
			reload_left=w.reload
			if u.position.distance_to(u.raid.player.position)<22: u.raid.sound.play("reload",.32)
		return
	if u.cooldown>0: return
	var origin=u.center()+Vector3.UP*.21
	var mark=u.target.position+Vector3.UP*.68
	if u.raid.blocked(origin,mark): return
	var lead=u.target.velocity.slide(Vector3.UP).limit_length(7)*minf(.18,origin.distance_to(mark)/w.speed)*.62
	u.raid.volley(u,origin,mark+lead,w,.114 if u.weapon=="Scatter" else .07)
	Catalog.add(u.gear,w.ammo,-1)
	magazine-=1
	if u.weapon=="Rifle" and burst==0:
		burst=1
		u.cooldown=.18
	else:
		burst=0
		u.cooldown=randf_range(.94,1.62)/u.aggression
	u.visual.kick=1
	if u.position.distance_to(u.raid.player.position)<30: u.raid.sound.play(u.weapon,.39)
