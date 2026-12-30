extends Raid

# Use the ordinary physics player, camera, weapons and gear. The host runs
# rival steering, the circle, revivals and the final result for both players.
var squad
var units={}
var insects={}
var partner
var previous_hp=0.0
var watch_camera
var showdown=false
var field=false
var evacuation=false
var drop_map=preload("res://scripts/ui/eagle_map.gd").new()
var release_time=0.0
var drop_cinematic=false
var watch_subject=-1
var watch_yaw=0.0
var drop_bird
var riding=false
var landing=false
var case_near=-1
var exit_near=-1
var aid_near=-1
var last_armour=0
var last_gun=""
var concealed=false
var previous_hits=0
var last_confirm=0
var world=preload("res://scripts/world/match_wood.gd").new()
var spectator=-1
var witness=0
var flight_nodes=[]
var friendlies={}
var partner_id=-1
var touched={}
var secured={}
var awarded=false
var remote_motion={}
var sample_age=0.0
# Wire order is shared by the two field modes. Zero or a missing field
# uses the position samples alone, as on older clients.
const POSES=["idle","sprint","air","land","climb","pull","reload","roll",
	"aim","dive","slide","crouch","vault","swing","kick","wallrun"]
var team_pickups=[]
var opened_boxes={}

class MatchProfile extends Profile:
	func save():
		return true

func setup(owner_squad,source,snapshot):
	standing=true
	squad=owner_squad
	var kit=MatchProfile.new()
	kit.data=source.data.duplicate(true)
	field=snapshot.get("field",false)
	showdown=snapshot.get("mode","")=="showdown"
	evacuation=snapshot.get("raid",false)
	relaxed=field and snapshot.get("mode","")=="solo" and snapshot.get("guided",false)
	kit.data.quick=snapshot.duration<=600
	kit.deploy(0)
	kit.report.erase("chapter")
	if field:
		var me=snapshot.players.filter(func(u): return u.id==squad.me)[0]
		kit.data.skills={"Combat":0,"Mobility":0,"Survival":0,"Scavenging":0}
		kit.data.mastery={}
		kit.data.rooms=[]
		kit.data.easy=false
		kit.data.species="Red"
		kit.bag={"Sling":1,"Pebbles":30,"Dressing":2}
		for id in me.kit: Catalog.add(kit.bag,id)
		kit.bag[me.gun]=1
		kit.bag[Catalog.GUNS[me.gun].ammo]=60 if evacuation else 24
	levels.breakable=field
	start(kit,squad.main.sfx)
	if not evacuation: forest.set_autumn(true)
	player.position=Oakwood.at(Vector2(-2*squad.me,69))+Vector3.UP*.35
	if field:
		sites.index_cases(snapshot.boxes)
		clock.duration=snapshot.duration
		clock.dusk=clock.duration*.8
		clock.night=clock.duration*.9
		var me=snapshot.players.filter(func(u): return u.id==squad.me)[0]
		player.position=squad.pos(me)+Vector3.UP*.4
		player.select(me.gun)
		riding=me.airborne
		if riding:
			# The opaque route map covers the whole viewport until release.
			hide()
			drop_bird=preload("res://scenes/bird.tscn").instantiate()
			add_child(drop_bird)
			drop_bird.position=player.position+Vector3.UP*3
		for cache in forest.caches: cache.object.queue_free()
		forest.caches.clear()
		for b in snapshot.flights:
			var craft=preload("res://scenes/bird.tscn").instantiate()
			add_child(craft)
			craft.hide()
			flight_nodes.append(craft)
			var pad=Woodland.beacon().attach(forest,squad.pos(b))
			world.label(pad,b.name,Color("afff86"),2.9)
		world.build(self,snapshot)
		if showdown:
			build_showdown()
			player.yaw=me.yaw
		if not evacuation and source.data.wins>0:
			world.badge(player.model,mini(7,int(source.data.league/100)))
	previous_hp=player.hp
	player.view(0)
	player.reset_physics_interpolation()
	watch_camera=Camera3D.new()
	add_child(watch_camera)
	message("SHOWDOWN   •   Two gun cases   •   Last squirrel standing" if showdown else "Find supplies and call any open exit" if evacuation else "Steer your leaf   •   Avoid the Swarm")

func build_showdown():
	# A low striped rail marks the permanent edge outside the moving Swarm.
	var rail=Carve.new()
	for i in 64:
		var a=Oakwood.at(Vector2.from_angle(i*TAU/64)*30.5)
		var b=Oakwood.at(Vector2.from_angle((i+1)*TAU/64)*30.5)
		rail.beam(a-Vector3.UP*.25,a+Vector3.UP*1.15,.13,.1,"54271c",6)
		rail.beam(a+Vector3.UP*.82,b+Vector3.UP*.82,.09,.09,"ffb62e" if i%2 else "f05432",6)
	rail.attach(forest)
	# Offset paired cover leaves two clear approaches to the gun cases.
	for side in [-1,1]:
		for lane in [-1,1]:
			var base=Oakwood.at(Vector2(side*7,lane*5))
			var cover=Carve.new()
			var dims=Vector3(1.3,1.65,3.4)
			cover.block(Vector3.ZERO,dims,"734025")
			for h in [-.58,.58]:
				cover.block(Vector3.UP*h,Vector3(1.38,.16,3.45),"ffbe42")
			cover.attach(forest,base+Vector3.UP*.75)
			forest.solid(base+Vector3.UP*.75,dims,true,"stone")

func position_duelist(walls):
	var origin=Oakwood.flat(player.position)
	for radius in range(10):
		for i in 12:
			var q=origin+Vector2.from_angle(i*TAU/12)*radius
			var free=true
			for w in walls:
				var delta=(q-Vector2(w[0],w[1])).abs()
				var blocked_here=(delta.x<w[2]+.3 and delta.y<w[3]+.3) if w[3]>0 else delta.length()<w[2]+.3
				if blocked_here:
					free=false
					break
			if free:
				player.position=Oakwood.at(q)+Vector3.UP*.4
				player.view(0)
				player.reset_physics_interpolation()
				return

func damage(target,amount,from,friendly,headshot=false,weapon_id=""):
	if not friendly or target.dead or not target.has_meta("seat"): return
	var power=clampi(roundi(amount),1,200)
	if field: squad.bridge.impact(target.get_meta("seat"),power,target.snared>0,headshot)
	elif squad.bridge: squad.bridge.impact(target.get_meta("seat"),power,target.snared>0)
	target.snared=0
	# Field games can reject a hit (e.g. a dodge). Only the legacy bridge
	# lacks confirmations and needs local feedback.
	if field: return
	target.visual.sting=1
	record_hit(target,target.hp,minf(target.hp,power),0,false,headshot,"")

func confirm_hits(mine,snapshot):
	var receipts=mine.get("confirms",[])
	if receipts.is_empty() or receipts.back().seq<=last_confirm: return
	# A solo down and the resulting kill can arrive in the same snapshot.
	var finished={}
	for event in receipts:
		if event.seq>last_confirm and event.result=="kill" and event.amount==0:
			finished[int(event.target)]=true
	for event in receipts:
		if event.seq<=last_confirm: continue
		last_confirm=int(event.seq)
		var id=int(event.target)
		var target=units.get(id) if id>=0 else insects.get(-id)
		if not is_instance_valid(target) or not target is Enemy: target=null
		var result=event.result
		if result=="down" and finished.has(id):
			result="kill"
			finished.erase(id)
		elif result=="kill" and event.amount==0 and not finished.has(id):
			continue
		if target and event.amount>0: target.visual.sting=1
		record_hit(target,target.hp if target else 0,event.amount,event.armour,event.broke,event.head,result)
		if result=="": continue
		var victim=target.kind if target else ("Rival" if id>=0 else "Insect")
		for u in snapshot.players:
			if u.id==id:
				victim=u.name
				break
		downed=result=="down"
		kill_time=1.35
		elimination=("DOWNED" if downed else "ELIMINATED")+"   •   "+victim.to_upper()
		if event.head: elimination+="   •   HEADSHOT"
		if not downed and id>=0:
			streak=streak+1 if streak_time>0 else 1
			streak_time=4.0
	feedback.flush(sound)

func pose_code(model):
	var index=POSES.find(model.action)
	if index<=0: return 0
	var amount=model.progress if model.action=="reload" else model.phase
	return (index<<8) | roundi(clampf(amount,0.,1.)*255.)

func send_pose():
	if riding: return
	var p=player.position
	if field and concealed!=stealth.hidden:
		concealed=stealth.hidden
		squad.bridge.command("hide",concealed)
	if field and last_gun!=player.weapon and player.weapon!="Sling":
		last_gun=player.weapon
		squad.bridge.command("equip",last_gun)
	if field and last_armour!=player.armor:
		squad.bridge.command("armour",roundi(player.armor))
		last_armour=player.armor
	player.position.x=clampf(p.x,-Oakwood.LIMIT,Oakwood.LIMIT)
	player.position.z=clampf(p.z,-Oakwood.LIMIT,Oakwood.LIMIT)
	if squad.bridge:
		var playing=squad.main.menus.state==""
		squad.bridge.scout(player.position.x,p.y,player.position.z,wrapf(player.yaw,-PI,PI),
			playing and player.velocity.length()>.1,(player.hp-previous_hp)*100.0/player.traits[4],
			playing and player.dodge>0,pose_code(player.model) if playing else 0)
	previous_hp=player.hp

func sync_frame(snapshot):
	sample_age=0.0
	clock.elapsed=snapshot.elapsed
	var mine=squad.my_unit
	if field:
		confirm_hits(mine,snapshot)
		field_frame(snapshot,mine)
	var ratio=player.traits[4]/100.0
	var hp=mine.hp*ratio
	if hp<previous_hp:
		player.pain=.45
		player.recovery_delay=5
		sound.play("hurt",.5)
	if hp<=0 and previous_hp>0:
		squad.main.controls.reset()
		player.reset_traversal()
		drop_cinematic=false
		player.model.pose(.1,0,"dead")
	if hp>0 and previous_hp<=0:
		squad.main.controls.reset()
		if field:
			player.reset_traversal()
			player.position=squad.pos(mine)
			player.leave_sights()
			player.reset_physics_interpolation()
		player.camera.current=true
	player.hp=hp
	previous_hp=hp
	if mine.out or mine.get("boarded",false): watch_camera.current=true
	var present={}
	for u in snapshot.players:
		var id=int(u.id)
		if id==squad.me: continue
		present[id]=true
		var hostile=u.team!=mine.team
		if not units.has(id):
			if hostile:
				var rival=spawn("Rival",squad.pos(u),u.get("name","") if u.get("bot",false) else "")
				rival.set_meta("seat",id)
				rival.max_hp=100
				rival.visual.equip(u.gun)
				units[id]=rival
			else:
				partner_id=id
				partner=preload("res://scenes/squirrel.tscn").instantiate()
				add_child(partner)
				partner.build("Grey",u.gun)
				partner.position=squad.pos(u)
				units[id]=partner
			units[id].rotation.y=u.yaw
			units[id].reset_physics_interpolation()
		var body=units[id]
		# Passengers still on the eagle share a position and have no hitbox.
		body.visible=not u.out and not u.get("boarded",false) and not u.get("airborne",false)
		if hostile:
			if body.weapon!=u.gun:
				body.weapon=u.gun
				body.visual.equip(u.gun)
			body.hp=u.hp
			body.collision_layer=2 if body.visible and (u.hp>0 or (evacuation and u.bleed>0)) else 0
			if u.hp<=0: enemies.erase(body)
			elif not enemies.has(body): enemies.append(body)
		elif body.current!=u.gun:
			body.equip(u.gun)
		remote_cues(u,body,snapshot.step,hostile)
	for id in units:
		if not present.has(id):
			remote_motion.erase(id)
			units[id].hide()
			if units[id] is Enemy:
				units[id].collision_layer=0
				enemies.erase(units[id])

func active_scout(u):
	return u.hp>0 and not u.out and not u.get("boarded",false) and not u.get("airborne",false) and not u.get("hidden",false)

func remote_shot(u,visual,here,hostile):
	var chest=here+Vector3.UP
	var weapon=u.get("shotGun",u.gun)
	var end=Vector3(u.tx,u.get("ty",0.0),u.tz)+Vector3.UP
	var aim=chest.direction_to(end)
	if aim.is_zero_approx(): aim=-visual.global_basis.z.normalized()
	# A sling shot can arrive while the last equipped gun is still on display.
	var equipped=visual.current==weapon and visual.is_visible_in_tree()
	visual.kick=1 if equipped else 0
	var muzzle=visual.flare.global_position if equipped and visual.flare else chest+aim*.65
	fx.muzzle(muzzle,aim,weapon)
	# Clip the host's aim line against scenery once for effects and traces.
	# Only confirm_hits reports damage.
	var surface=ray(chest,end)
	if surface:
		end=surface.position
		fx.impact(end,surface.normal,surface.collider)
		var radius=Catalog.GUNS[weapon].get("blast",0.0)
		if radius>0: fx.explode(end+surface.normal*.08,radius,weapon in ["Cannon","Blaster"])
	if hostile:
		audio_cues.emit_at("shot",chest,weapon,.89)
		audio_cues.pass_by(chest,end)
		if here.distance_squared_to(player.position)<33*33:
			squad.traces.append([chest,end,.1])

func remote_cues(u,body,step,hostile):
	# Compare consecutive host samples, never the interpolated/render position.
	# The first packet (including a late join) just establishes the counters.
	var id=int(u.id)
	var here=squad.pos(u)
	var reloads=u.get("reloadingAt",-1)
	var loading=u.get("reload",0)>0
	var bot=u.get("bot",true)
	var blast_at=u.blast.at if u.has("blast") else -1
	var last=remote_motion.get(id)
	if last==null:
		remote_motion[id]={"point":here,"shots":u.shots,"blast":blast_at,"reloads":reloads,"loading":loading,"step":step,"stride":0.0}
		return
	if step<=last.step: return
	var gap=step-last.step
	var fresh=not riding and gap<=8
	# Commands accepted after a snapshot carry that tick's number. A thrown
	# grenade can still go off after the thrower is down or hidden.
	if fresh and blast_at>last.blast and blast_at>=last.step and blast_at<=step:
		var point=squad.pos(u.blast)
		fx.explode(point,5.2,false)
		sound.at("boom",point,.9)
	var active=fresh and active_scout(u) and not (bot and u.get("glide",0)>0)
	if active and u.shots>last.shots:
		remote_shot(u,body.visual if hostile else body,here,hostile)
	if active and hostile:
		if (loading and not last.loading) or reloads>last.reloads:
			audio_cues.emit_at("reload",here+Vector3.UP,"reload",.6)
		var delta=here-last.point
		var travelled=Vector2(delta.x,delta.z).length()
		# Ignore network corrections, lifts, vertical motion and blocked bots.
		if u.run and travelled>.01 and travelled<=gap*.75 and absf(delta.y)<gap*.4:
			last.stride+=travelled
			if last.stride>=1.75:
				last.stride=fmod(last.stride,1.75)
				# The host knows when bots land. Player poses also cover
				# climbing/gliding, so confirm a surface under nearby feet.
				if bot or (here.distance_squared_to(player.position)<24*24 and ray(here+Vector3.UP*.24,here-Vector3.UP*.24)):
					audio_cues.emit_at("step",here+Vector3.UP*.12,"step" if levels.layer(here)!=0 else "leaves",.64)
		else: last.stride=0.0
	else: last.stride=0.0
	last.point=here
	last.shots=u.shots
	last.blast=maxf(last.blast,blast_at)
	last.reloads=reloads
	last.loading=loading
	last.step=step

func crate_cues(s):
	# Team totals advance only on successful pickups, avoiding a second
	# traversal of the whole crate array on ordinary movement packets.
	if s.teams==team_pickups: return
	var initial=team_pickups.is_empty()
	team_pickups=s.teams.duplicate()
	for i in s.boxes.size():
		var b=s.boxes[i]
		if not b.taken or opened_boxes.has(i): continue
		opened_boxes[i]=true
		if initial or riding or not b.has("by"): continue
		if b.has("alarm") and player.position.distance_to(squad.pos(b))<40:
			sound.play("boss",.7)
		for u in s.players:
			if u.id!=b.by: continue
			if u.team!=squad.my_unit.team and active_scout(u):
				audio_cues.emit_at("crate",squad.pos(b)+Vector3.UP*.45,"crate",.8)
			break

func sync_insects(s):
	var seen={}
	for bug in s.bugs:
		var id=int(bug.id)
		seen[id]=true
		if not insects.has(id):
			var actor=spawn(squad.BUGS[int(bug.kind)],squad.pos(bug))
			actor.max_hp=bug.max
			actor.set_meta("seat",-id)
			actor.rotation.y=bug.yaw
			actor.reset_physics_interpolation()
			insects[id]=actor
			if bug.kind==3:
				queen=actor
				sound.play("boss")
		insects[id].hp=bug.hp
	for id in insects.keys():
		if seen.has(id): continue
		var actor=insects[id]
		enemies.erase(actor)
		actor.collision_layer=0
		actor.queue_free()
		insects.erase(id)

func animate_remote(u,visual,travel:Vector3,weight:float,dt:float):
	var code=int(u.get("motion",0))
	var mode=POSES[code>>8] if code>0 and code<4096 else "idle"
	var stage=(code&255)/255.
	var speed=Vector2(travel.x,travel.z).length()
	if u.hp<=0 or sample_age>.30:
		mode="dead" if u.hp<=0 else "idle"
		stage=0.
		speed=0.
		travel=Vector3.ZERO
	elif u.get("bot",false) and u.get("glide",0)>0:
		mode="air"
	elif u.get("bot",false) and u.get("reload",0)>0:
		mode="reload"
		stage=clampf(1.-u.reload*.05/Catalog.GUNS[u.gun].reload,0.,1.)
	elif mode=="idle":
		if u.delay>0: mode="aim"
		elif speed>6.4: mode="sprint"
	if mode=="sprint" and speed<.1: mode="idle"
	if mode in ["climb","pull"]: speed=Vector2(travel.x,travel.y).length()
	# Keep the spin axis while waiting for the next sample of a sideways roll.
	if mode=="roll" and visual.action=="roll" and speed<.01: travel=visual.travel
	if mode!="dead": visual.rotation.z=move_toward(visual.rotation.z,0.,dt*6.)
	# Interpolate phase over the same host sample as position. A replacement
	# action or a late join starts at its current phase without replaying it.
	var previous=visual.progress if mode=="reload" else visual.phase
	if mode==visual.action and stage>=previous: stage=lerpf(previous,stage,weight)
	visual.travel=travel
	visual.phase=stage
	visual.progress=stage if mode=="reload" else 0.
	visual.pose(dt,speed,mode)

func interpolate(dt):
	sample_age+=dt
	var weight=squad.blend_step(dt)
	var mine=squad.my_unit
	# Downed and spectating clients skip the normal raid tick.
	if mine.hp<=0: fx.tick(dt)
	if field and not mine.hp and not mine.out and not mine.get("boarded",false):
		squad.move_remote(player,squad.pos(mine),player.rotation.y,weight)
		player.view(dt)
	if evacuation:
		for bug in squad.state.bugs:
			var actor=insects[int(bug.id)]
			squad.move_remote(actor,squad.pos(bug),bug.yaw,weight)
			actor.detail()
			if actor.visual.visible: actor.visual.pose(dt,3,"warn" if bug.delay>15 else "idle")
	for u in squad.state.players:
		var id=int(u.id)
		if id==squad.me or u.out or u.get("boarded",false): continue
		var body=units[id]
		var old=body.position
		var jumped=squad.move_remote(body,squad.pos(u),u.yaw,weight)
		var displacement=Vector3.ZERO if jumped else (body.position-old)/maxf(dt,.001)
		if body is Enemy:
			body.velocity=displacement
			body.detail()
			if not body.visual.visible: continue
		var visual=body.visual if body is Enemy else body
		var local=displacement.rotated(Vector3.UP,-body.rotation.y)
		animate_remote(u,visual,local.limit_length(18.),weight,dt)
	if squad.my_unit.out or squad.my_unit.get("boarded",false):
		var live=squad.state.players.filter(func(u): return u.hp>0 and u.id!=squad.me)
		if live.is_empty(): return
		var friends=live.filter(func(u): return u.team==squad.my_unit.team)
		var id=int((friends[0] if friends else live[witness%live.size()]).id)
		var subject=units[id]
		var focus=subject.position+Vector3.UP
		var fresh=id!=watch_subject or watch_camera.position.distance_squared_to(focus)>100
		watch_subject=id
		watch_yaw=subject.rotation.y if fresh else lerp_angle(watch_yaw,subject.rotation.y,1-exp(-8*dt))
		var arm=Vector3(0,2,4).rotated(Vector3.UP,watch_yaw)
		var hit=ray(focus,focus+arm)
		var room=clampf((focus.distance_to(hit.position)-.24)/arm.length(),.015,1) if hit else 1.0
		watch_camera.position=focus+arm*room
		watch_camera.look_at(focus)
		if fresh: watch_camera.reset_physics_interpolation()
	for t in squad.traces: t[2]-=dt
	squad.traces=squad.traces.filter(func(t): return t[2]>0)

func terrain():
	var heights=[]
	for z in range(-Oakwood.LIMIT,Oakwood.LIMIT+1):
		var row=[]
		for x in range(-Oakwood.LIMIT,Oakwood.LIMIT+1): row.append(snappedf(Oakwood.height(x,z),.01))
		heights.append(row)
	var pads=[]
	for gate in levels.pads:
		var b=gate.dest
		pads.append({"x":gate.p.x,"y":gate.p.y,"z":gate.p.z,"dest":{"x":b.x,"y":b.y,"z":b.z},"target":gate.target})
	# These projections stay on the host. Clients receive no extra wall data.
	var decks=[[],squad.collision_map(levels.HEIGHT[1]),squad.collision_map(levels.HEIGHT[2])]
	return {"walls":squad.collision_map(),"height":heights,"pads":pads,"layerWalls":decks}

func field_frame(s,mine):
	if evacuation: sync_insects(s)
	crate_cues(s)
	if riding:
		player.position=squad.pos(mine)
		drop_bird.position=player.position+Vector3.UP*3.15
		drop_bird.rotation.y=atan2(-s.flight.x,-s.flight.z)
		player.yaw=drop_bird.rotation.y
		player.view(0)
		if not mine.airborne:
			riding=false
			show()
			landing=true
			# Simultaneous jumpers must glide past each other without
			# becoming moving platforms. World collisions stay enabled.
			player.set_collision_mask_value(2,false)
			player.reset_traversal()
			release_time=1.15
			drop_cinematic=true
			player.entry_view=1.0
			drop_bird.reset_physics_interpolation()
			squad.main.controls.reset()
			if not squad.main.controls.mobile and squad.main.menus.state=="":
				Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
			player.velocity=Vector3(s.flight.x,-2,s.flight.z)*4
			player.view(0)
			player.reset_physics_interpolation()
			sound.play("rush")
	if mine.get("hurtAt",-1)>previous_hits:
		previous_hits=mine.hurtAt
		for u in s.players:
			if u.id==mine.source:
				feedback.incoming(Vector2(u.x-mine.x,u.z-mine.z))
		if mine.armour<last_armour:
			var spent=last_armour-mine.armour
			player.armor_spent+=maxf(0,spent-player.bark)
			player.bark=maxf(0,player.bark-spent)
			player.refresh_armor()
			last_armour=player.armor
			if last_armour<=0: sound.play("snap")
	if not mine.out:
		var stocks={}
		for token in mine.bag:
			var item=token if token is String else squad.FINDS[int(token)]
			var amount=1 if token is String else squad.AMOUNTS[int(token)]
			Catalog.add(stocks,item,amount)
		for id in stocks:
			var amount=stocks[id]-touched.get(id,0)
			if amount<=0: continue
			Catalog.add(profile.bag,id,amount)
			if id in Catalog.GUNS: Catalog.add(profile.bag,Catalog.GUNS[id].ammo,24)
			player.sync()
			if id in Catalog.GUNS:
				if player.weapon in ["Sling","Pistol"] and not player.aiming and player.cooldown<=0:
					player.select(id)
				elif id!=player.weapon:
					player.swap_weapon=id
				var gun=Catalog.GUNS[id]
				var held=Catalog.GUNS[player.weapon]
				var delta=int(gun.damage*gun.pellets-held.damage*held.pellets)
				var compare="   •   %+d per shot   •   Swap"%delta if id!=player.weapon else ""
				message(Catalog.tier(id)+"   •   "+Catalog.title(id)+compare)
		var removed=false
		for id in touched:
			var spent=touched[id]-stocks.get(id,0)
			if spent>0 and profile.bag.has(id):
				Catalog.add(profile.bag,id,-mini(spent,profile.bag[id]))
				removed=true
		if removed: player.sync()
		touched=stocks
	for i in s.flights.size():
		var b=s.flights[i]
		var craft=flight_nodes[i]
		if b.due>0 and not craft.visible: sound.play("call")
		craft.visible=b.due>0
		if craft.visible:
			var pad=squad.pos(b)
			var remaining=maxf(0,b.due-s.elapsed)
			craft.approach(pad,pad,remaining,.05)
			if b.name!="Burrow": audio_cues.approach(craft,remaining)
			world.flare(self,pad,i)
		else: world.clear_flare(i)
	world.frame(self,s,mine)

func tick(dt,c):
	if field and world.ride(self,dt,c):
		fx.tick(dt)
		return
	if field and riding:
		drop_bird.flap(dt)
		if c.has("use") or c.has("jump"): drop_map.jump(squad)
		return
	if landing:
		if player.is_on_floor() or player.climbing:
			landing=false
			if relaxed: squad.bridge.command("landed")
			player.set_collision_mask_value(2,true)
		else:
			c.jump_held=true
			player.stamina=player.traits[3]
	if field and squad.my_unit.get("snared",0)>squad.state.step:
		c.move=Vector2.ZERO
		c.snared=true
	# The opening camera uses the same lens collision as ordinary movement.
	# Manual look or combat immediately gives the player camera ownership.
	if release_time>0:
		if not landing or c.get("looking",false) or c.look.length_squared()>0 or c.aim_held or c.fire_held or c.has("fire"):
			drop_cinematic=false
		player.entry_view=smoothstep(0,1.15,release_time) if drop_cinematic else 0.0
	super.tick(dt,c)
	if showdown:
		var bounded=Oakwood.flat(player.position).limit_length(30.0)
		player.position.x=bounded.x
		player.position.z=bounded.y
	if release_time>0:
		release_time=maxf(0,release_time-dt)
		drop_bird.flap(dt)
		drop_bird.position-=drop_bird.basis.z*14.25*dt
		if release_time==0:
			player.entry_view=0
			drop_cinematic=false
			drop_bird.queue_free()
	if field:
		world.bounce(self)
		if showdown:
			location="Showdown"
			return
		if levels.update(self,dt): return
		location=world.MAPS[int(squad.state.map)]
		for name_ in Oakwood.DENS:
			var d=Oakwood.flat(player.position)-Oakwood.DENS[name_]
			if absf(d.x)<10 and d.y>12 and d.y<29: location=name_
		if levels.layer(player.position)==0:
			for title in Oakwood.Trail.SITES:
				if Oakwood.flat(player.position).distance_to(Oakwood.Trail.SITES[title])<14:
					location=title
					break

func case_capacity():
	return 20 if "Pack" in squad.my_unit.kit else 10

func contextual():
	super.contextual()
	if not field: return
	exit_near=-1
	case_near=-1
	aid_near=-1
	if player.position.distance_to(world.cart.position)<2.3:
		prompt="Ride ore cart"
		return
	if gate: return
	var best=2.4
	for i in squad.state.boxes.size():
		var box=squad.state.boxes[i]
		if box.taken: continue
		var distance=player.position.distance_to(squad.pos(box))
		if distance>best: continue
		if blocked(player.position+Vector3.UP,squad.pos(box)+Vector3.UP*.65): continue
		case_near=i
		best=distance
	if case_near>=0:
		var box=squad.state.boxes[case_near]
		prompt=("Alarmed cache" if box.has("alarm") else "Inspect crate")+"  •  "+str(box.get("stock",[box.item]).size())+" stack(s)"
		if squad.my_unit.bag.size()>=case_capacity(): prompt="Inspect crate  •  Pack full"
		return
	if not evacuation: return
	for other in squad.state.players:
		if other.hp or other.out or other.get("boarded",false) or player.position.distance_to(squad.pos(other))>=2.4: continue
		aid_near=int(other.id)
		if other.team!=squad.my_unit.team: prompt="Rescue stranger   •   Stay for 2s"
		elif squad.my_unit.get("drag",-1)==other.id: prompt="Release partner to revive"
		else: prompt="Drag partner   •   Stand close to revive"
		return
	for i in squad.state.flights.size():
		var b=squad.state.flights[i]
		if player.position.distance_to(squad.pos(b))>4: continue
		if b.due>0:
			prompt="Boarding in %ds"%maxi(0,ceili(b.due-clock.elapsed))
		elif b.open>clock.elapsed or b.close<clock.elapsed+b.wait: prompt="Exit closed"
		elif flight_locked(i): prompt="Need a battery for the tunnel" if i==3 else "Find seeds for the pigeon"
		else:
			exit_near=i
			prompt="Call "+b.name+"   •   %ds"%b.wait
		return

func interact():
	if field and player.position.distance_to(world.cart.position)<2.3:
		world.passenger=true
		world.cart_from=clock.elapsed
		return
	if field and case_near>=0:
		squad.main.menus.Salvage.inspect_network(squad.main.menus,case_near)
		return
	if field and aid_near>=0:
		squad.bridge.command("aid",aid_near)
		return
	if field and exit_near>=0:
		squad.bridge.command("call",exit_near)
		return
	super.interact()

func flight_locked(i):
	return (i==3 and 5 not in squad.my_unit.bag) or (i==4 and 11 not in squad.my_unit.bag)

func navigation():
	if not field or riding or landing or squad.my_unit.hp<=0 or squad.finished(): return {}
	var s=squad.state
	var mine=squad.my_unit
	var p=player.position
	if evacuation:
		var choices=[]
		for i in s.flights.size():
			var b=s.flights[i]
			choices.append({"point":squad.pos(b),"name":b.name,"wait":b.wait,"close":b.close,
				"available":b.open<=s.elapsed and s.elapsed+b.wait<=b.close,
				"locked":flight_locked(i),"due":b.due,"grace":4})
		return Navigator.exit_goal(p,levels.pads,choices,s.elapsed)
	if not relaxed: return {}
	var safe=Navigator.swarm_goal(p,s,levels.pads)
	if not safe.is_empty(): return safe
	if player.weapon in ["Sling","Pistol"] and mine.bag.size()<case_capacity():
		var boxes=[]
		for b in s.boxes:
			if b.taken or b.has("alarm"): continue
			var id=squad.FINDS[int(b.item)]
			if id not in Catalog.GUNS or id in ["Pistol","Sling"]: continue
			boxes.append({"point":squad.pos(b),"label":"Find "+Catalog.title(id),"detail":"Use to open gun box"})
		var projected=Navigator.forecast(s,20)
		if projected.r<=5: return {}
		var loot=Navigator.supply_goal(p,boxes,projected,45)
		if not loot.is_empty(): return loot
	return {}
