extends SceneTree
var failures=0
var checks=0

func _initialize():
	if not "--test-profile" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(ok,label):
	checks+=1
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://camera-motion-test.json"
	game.deploy()
	game.set_physics_process(false)
	var r=game.raid
	var p=r.player
	var base=Vector3(0,80,0)
	r.forest.solid(base-Vector3.UP*.1,Vector3(30,.2,30))
	await physics_frame
	p.position=base
	p.pitch=0
	p.yaw=0
	p.view(0)
	var dt=1.0/60
	for i in 6: p.tick(dt,game.controls.sample(dt))
	var y=p.camera.global_position.y
	p.position.y+=.12
	p.view(dt)
	check(p.camera.global_position.y-y<.06,"ground step damped")
	for i in 24: p.view(dt)
	check(absf(p.camera.global_position.y-y-.12)<.002,"height settles")
	p.position.y+=2
	p.view(dt)
	check(absf(p.camera.global_position.y-y-2.12)<.002,"large height change does not drag")
	p.position=base
	p.view(0)
	for hz in [30,60,120]:
		var delta=1.0/hz
		p.recoil=0
		p.recoil_speed=.04*27.5
		for i in int(hz/10): p.view(delta)
		check(absf(p.recoil-.11*exp(-2))<.00001,"kick at "+str(hz))
		p.recoil=0
		p.recoil_speed=0
		p.recover_arm(.3,delta)
		for i in hz: p.recover_arm(.3,delta)
		p.recover_arm(1,delta)
		check(is_equal_approx(p.camera_arm,.3),"single gap at "+str(hz))
		for i in int(hz/2)-1: p.recover_arm(1,delta)
		check(absf(p.camera_arm-(1-.7*exp(-4.5)))<.00001,"camera release at "+str(hz))
		for rate in [16.0,24.0]:
			p.recoil_rate=rate
			p.recoil_speed=.04*rate*1.375
			for i in int(hz/10): p.view(delta)
			check(absf(p.recoil-.004*rate*1.375*exp(-rate*.1))<.00001,"weapon recovery at "+str(hz))
			p.recoil=0
			p.recoil_speed=0
		p.recoil_rate=20.0
	var wall=r.forest.solid(base+Vector3(0,1.5,2),Vector3(4,4,.4))
	await physics_frame
	p.view(dt)
	check(p.camera.position.z<1.65,"solid wall retracts lens immediately")
	p.entry_view=1
	p.view(0)
	check(p.camera.position.z<1.65,"eagle-entry camera also retracts against scenery")
	p.entry_view=0
	p.view(0)
	p.view(dt)
	var tight=p.camera.position.z
	wall.queue_free()
	await physics_frame
	p.view(dt)
	check(absf(p.camera.position.z-tight)<.001,"no kick on wall exit")
	for i in 36: p.view(dt)
	check(absf(p.camera.position.z-p.view_distance)<.03,"open camera distance restored")
	p.zoom=1.0
	p.weapon="Rifle"
	p.view(0)
	var fov=p.camera.fov
	p.weapon="Precision"
	p.view(dt)
	check(p.camera.fov<fov and p.camera.fov>fov-3,"optic switch eased")
	for i in 12: p.view(dt)
	check(p.camera.fov==25 and p.camera.global_position==p.muzzle_position(),"scope settles at eye")
	p.follow_heading(dt,{"move_id":12,"look":Vector2.ZERO,"aim_held":false,"fire_held":false,"move":Vector2(.10,0)})
	check(absf(p.yaw)<.002,"thumb drift does not jerk view")
	# The look thumb must retain ownership when the movement thumb crosses
	# through neutral without lifting.
	var pad=game.controls
	pad.fingers[4]="move"
	pad.move_id=13
	pad.stick=Vector2.ZERO
	var cmd=pad.sample(dt)
	check(cmd.move_id==13,"neutral stick retains gesture identity")
	p.follow_heading(dt,cmd)
	cmd.look=Vector2(100,0)
	p.follow_heading(dt,cmd)
	check(p.manual_view,"look claims camera during neutral")
	pad.stick=Vector2.RIGHT
	p.follow_heading(dt,pad.sample(dt))
	check(p.manual_view and p.stick_id==13,"manual view persists through neutral")
	pad.reset()
	p.follow_heading(dt,pad.sample(dt))
	check(not p.manual_view,"release restores auto follow")
	print(checks," camera checks / ",failures," failures")
	quit(failures)
