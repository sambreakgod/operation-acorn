extends SceneTree
class CueLog:
	var heard=[]
	func impact(cue): heard.append(cue)

var errors=0
var passed=0

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	start.call_deferred()

func check(ok,line):
	if not ok:
		printerr("FAIL ",line)
		errors+=1
	else: passed+=1

func start():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://combat-test.json"
	game.deploy()
	var r=game.raid
	for enemy in r.enemies: enemy.queue_free()
	r.enemies.clear()
	r.rivals.clear()
	var p=r.player
	var base=Vector3(0,11,80)
	r.forest.solid(base-Vector3.UP*.1,Vector3(20,.2,34))
	p.position=base+Vector3.UP*.1
	p.velocity=Vector3.ZERO
	await frames(20)
	Input.action_press("forward")
	game.controls.taps.dodge=true
	await frames(7)
	check(p.dodge>0 and p.low and p.shape.shape.height<1.3 and p.position.y>11.1,"dive changes hitbox and lifts off")
	await frames(25)
	Input.action_press("sprint")
	Input.action_press("crouch")
	await frames(7)
	check(p.slide_time>0 and p.velocity.z< -8 and p.low,"combat slide")
	for key in ["sprint","forward","crouch"]: Input.action_release(key)
	await frames(45)
	p.position=base+Vector3.UP*.1
	p.velocity=Vector3.ZERO
	var wall=r.forest.solid(base+Vector3(0,.55,-1),Vector3(6,1.1,.38))
	Input.action_press("crouch")
	await frames(19)
	check(p.low and not p.peeking,"duck behind wall")
	Input.action_press("aim")
	await frames(14)
	check(p.peeking and not p.low,"aim exposes head")
	game.controls.taps.fire=true
	await frames(3)
	check(r.bullets.size()==1 and r.bullets[0].node.position.z<79 and p.bloom>0,"bullet clears cover")
	Input.action_release("aim")
	await frames(43)
	check(p.low and p.bloom==0,"duck and recover")
	Input.action_release("crouch")
	var foe=r.spawn("Stag",base+Vector3(0,.01,-2))
	var health=foe.hp
	r.gear.detonate(r,base+Vector3(0,.18,0))
	check(foe.hp==health and p.hp<100,"cover shields enemy and grenade hurts thrower")
	wall.queue_free()
	foe.queue_free()
	r.enemies.clear()
	game.controls.taps.trap=true
	await frames(40)
	check(r.gear.traps==0 and r.gear.active.size()==1,"arm trap")
	foe=r.spawn("Stag",p.position+Vector3.RIGHT*.98)
	foe.charge=.5
	await frames(4)
	check(foe.snared>3 and foe.charge<=0 and foe.hp<health and r.gear.active.is_empty(),"snare interrupts charge once")
	foe.queue_free()
	r.enemies.clear()
	game.controls.taps.grenade=true
	await frames(6)
	check(r.gear.grenades==1 and r.gear.active.size()==1 and r.gear.active[0].node.position.z<79,"throw forward")
	await frames(100)
	check(r.gear.active.is_empty(),"fuse expires")
	var controls=game.controls
	var layout=game.hud.layout
	layout.arrange(Vector2(1280,720),Vector2(32,8))
	controls.buttons=layout.positions.duplicate()
	controls.buttons.erase("stick")
	controls.radii=layout.radii
	for id in ["grenade","trap","dodge"]:
		var event=InputEventScreenTouch.new()
		event.position=controls.buttons[id]
		event.pressed=true
		controls.handle(event,1280)
		check(controls.sample(.016).has(id),"touch "+id)
		event.pressed=false
		controls.handle(event,1280)
	feedback_checks(r,p,base)
	game.set_physics_process(false)
	await handling_checks(r,p)
	print(passed," passed / ",errors," failed")
	quit(errors)

func frames(n):
	for i in n: await physics_frame

func feedback_checks(r,p,base):
	var cues=CueLog.new()
	var fx=r.feedback
	check(r.sound.streams.has_all(["hit","armour","break","headshot","down","kill"]),"six impact sounds available")
	p.model.fire_pulse(deg_to_rad(1.5),true)
	var kick=p.model.recoil_pose
	p.model.fire_pulse(deg_to_rad(1.5),false)
	check(kick>p.model.recoil_pose and p.model.recoil_pose>0,"reduced motion keeps a smaller weapon kick")
	for i in 60: p.model.pose(1./60)
	check(p.model.recoil_pose==0,"weapon comes back to rest")
	var stag=r.spawn("Stag",base+Vector3.FORWARD*8)
	stag.armour.fit(stag,10)
	var ant=r.spawn("Ant",base+Vector3.FORWARD*6)
	fx.tick(1)
	r.damage(stag,8,p.position,true)
	check(fx.marker=="armour" and fx.numbers[0].total==8,"armour counts once")
	r.damage(ant,2,p.position,true)
	r.damage(stag,10,p.position,true)
	r.damage(stag,2,p.position,true)
	fx.flush(cues)
	check(cues.heard==["break"] and fx.marker=="break","one break cue over softer pellets")
	check(fx.numbers.size()==2 and fx.numbers.back().total==20 and fx.numbers.back().armour==10,"pellets group per target")
	fx.tick(.3)
	r.damage(stag,3,p.position,true,true)
	fx.flush(cues)
	check(cues.heard.back()=="headshot" and fx.numbers.back().total==3,"headshot starts a fresh number after a pause")
	var remaining=stag.hp
	r.damage(stag,999,p.position,true)
	fx.flush(cues)
	check(cues.heard.back()=="kill" and fx.numbers.back().total==3+remaining,"overkill excluded")
	fx.tick(.6)
	check(fx.numbers.is_empty(),"expired damage cleared")

func handling_checks(r,p):
	check(p.HANDLING.has_all(Catalog.GUNS.keys()),"every weapon has a handling profile")
	check(p.aim_friction(90,40)>.8 and p.aim_friction(90,40)<1,"gentle fine aim")
	check(p.aim_friction(900,100)==1 and p.aim_friction(30,0)==1,"fast swipes and assist off")
	var fx=r.feedback
	fx.tick(1)
	fx.incoming(Vector2.ZERO)
	check(fx.warnings.is_empty(),"no invented bearing for environmental damage")
	fx.incoming(Vector2.UP)
	fx.incoming(Vector2(.01,-1))
	fx.incoming(Vector2.RIGHT)
	check(fx.warnings.size()==2,"repeated hits merge and distinct bearings persist")
	fx.tick(1)
	check(fx.warnings.is_empty(),"direction warning expires")
	p.position=Vector3(0,80,0)
	p.yaw=0
	p.pitch=0
	p.view(0)
	r.easy=false
	var eye=p.camera.global_position
	var forward=-p.camera.global_basis.z
	var right=p.camera.global_basis.x
	var plane=eye+forward*25
	var miss=eye+forward*110
	var target=r.spawn("Ant",plane)
	target.position=plane+right*.55-Vector3.UP*target.mid
	check(r.correct_aim(miss,0,90)==miss,"assist disabled")
	var corrected=r.correct_aim(miss,40,90)
	var shift=(corrected-plane).dot(right)
	check(shift>.05 and shift<.25,"near miss nudges partway without snapping")
	check(r.correct_aim(eye+forward*5,40,90)==eye+forward*5,"nearby wall takes precedence")
	target.position+=right*3
	check(r.correct_aim(miss,40,90)==miss,"outside the cone")
	target.position-=right*3
	r.forest.solid(eye+forward*12,Vector3(6,6,.5))
	await physics_frame
	check(r.correct_aim(miss,40,90)==miss,"no assist through cover")
