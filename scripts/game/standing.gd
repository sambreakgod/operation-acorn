extends Raid

# Use the ordinary physics player, camera, weapons and gear. The host runs
# rival steering, the circle, revivals and the final result for both players.
var squad
var units={}
var partner
var previous_hp=0.0
var watch_camera

class MatchProfile extends Profile:
	func save():
		return true

func setup(owner_squad,source,snapshot):
	standing=true
	squad=owner_squad
	var kit=MatchProfile.new()
	kit.data=source.data.duplicate(true)
	kit.data.quick=snapshot.duration==600
	kit.deploy(0)
	kit.report.erase("chapter")
	start(kit,squad.main.sfx)
	player.position=Oakwood.at(Vector2(-2*squad.me,69))+Vector3.UP*.35
	previous_hp=player.hp
	player.view(0)
	watch_camera=Camera3D.new()
	add_child(watch_camera)
	message("Stay inside the blue circle   •   Defeat the other teams")

func damage(target,amount,from,friendly,headshot=false,weapon_id=""):
	if not friendly or target.dead or not target.has_meta("seat"): return
	var power=clampi(roundi(amount),1,200)
	if squad.bridge: squad.bridge.impact(target.get_meta("seat"),power,target.snared>0)
	target.snared=0
	target.visual.sting=1
	last_victim=target
	chip=target.hp
	health_time=1.2
	damage_sum=power
	damage_time=.54
	damage_point=target.center()+Vector3.UP*target.mid
	critical=headshot
	player.hit=.16
	sound.play("ping" if headshot else "hit",.6)

func send_pose():
	var p=player.position
	player.position.x=clampf(p.x,-88,88)
	player.position.z=clampf(p.z,-88,88)
	if squad.bridge:
		squad.bridge.scout(player.position.x,p.y,player.position.z,wrapf(player.yaw,-PI,PI),player.velocity.length()>.1,(player.hp-previous_hp)*100.0/player.traits[4],player.dodge>0)
	previous_hp=player.hp

func sync_frame(snapshot):
	clock.elapsed=snapshot.elapsed
	var mine=squad.my_unit
	var ratio=player.traits[4]/100.0
	var hp=mine.hp*ratio
	if hp<previous_hp:
		player.pain=.45
		player.recovery_delay=5
		sound.play("hurt",.5)
	if hp<=0 and previous_hp>0:
		squad.main.controls.reset()
		player.model.pose(.1,0,"dead")
	if hp>0 and previous_hp<=0:
		squad.main.controls.reset()
		player.camera.current=true
	player.hp=hp
	previous_hp=hp
	if mine.out: watch_camera.current=true
	for u in snapshot.players:
		var id=int(u.id)
		if id==squad.me: continue
		if not units.has(id):
			if u.bot:
				var rival=spawn("Rival",squad.pos(u))
				rival.set_meta("seat",id)
				rival.max_hp=100
				rival.visual.equip(u.gun)
				units[id]=rival
			else:
				partner=preload("res://scenes/squirrel.tscn").instantiate()
				add_child(partner)
				partner.build("Grey","Rifle")
				partner.position=squad.pos(u)
				units[id]=partner
		var body=units[id]
		body.visible=not u.out
		if u.bot:
			body.hp=u.hp
			body.collision_layer=2 if u.hp>0 else 0
			if u.hp<=0: enemies.erase(body)
			elif not enemies.has(body): enemies.append(body)
			if u.shots>squad.shots.get(id,0):
				var hit=Vector3(u.tx,u.get("ty",Oakwood.height(u.tx,u.tz)),u.tz)+Vector3.UP
				if body.position.distance_to(player.position)<33:
					sound.play(u.gun,.33)
					squad.traces.append([body.center(),hit,.1])
				body.visual.kick=1
			squad.shots[id]=u.shots
	if is_instance_valid(partner) and not snapshot.players.any(func(u): return not u.bot and u.id!=squad.me):
		partner.hide()

func interpolate(dt):
	for u in squad.state.players:
		var id=int(u.id)
		if id==squad.me or u.out: continue
		var body=units[id]
		var target=squad.pos(u)
		if not u.bot: target.y=u.get("y",target.y)
		var weight=1-exp(-dt*20)
		var old=body.position
		body.position=old.lerp(target,weight)
		body.rotation.y=lerp_angle(body.rotation.y,u.yaw,weight)
		if u.bot:
			body.velocity=(body.position-old)/maxf(dt,.001)
			body.detail()
			if not body.visual.visible: continue
		var visual=body.visual if u.bot else body
		visual.pose(dt,6 if u.run else 0,"dead" if not u.hp else "aim" if u.delay>0 else "idle")
	if squad.my_unit.out and is_instance_valid(partner):
		var focus=partner.position+Vector3.UP
		watch_camera.position=focus+Vector3(0,2,4).rotated(Vector3.UP,partner.rotation.y)
		watch_camera.look_at(focus)
	for t in squad.traces: t[2]-=dt
	squad.traces=squad.traces.filter(func(t): return t[2]>0)
