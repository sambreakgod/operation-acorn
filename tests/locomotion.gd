extends SceneTree

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://locomotion-test.json"
	game.deploy()
	game.set_physics_process(false)
	var p=game.raid.player
	var dt=1.0/60
	var start=Vector3(-16,79,10)
	var ramp=game.raid.forest.solid(start-Vector3.UP*.1,Vector3(32,.2,90),false)
	var speeds=[]
	for angle in [0,.6,-.6]:
		p.velocity=Vector3.ZERO
		p.position=start+Vector3.UP*.1
		ramp.rotation.x=angle
		await physics_frame
		for i in 10: p.move_scout(dt,game.controls.sample(dt))
		var cmd=game.controls.sample(dt)
		cmd.move=Vector2.UP
		for i in 18: p.move_scout(dt,cmd)
		var from=p.position
		for i in 30:
			p.move_scout(dt,cmd)
			assert(p.is_on_floor())
		speeds.append(p.position.distance_to(from)/(30*dt))
	assert(speeds[0]>5 and speeds.max()-speeds.min()<.12)
	print("PASS flat, uphill and downhill speed ",speeds)
	var goal=Vector3.FORWARD*8.9
	var reference=Vector3.ZERO
	for hz in [30,60,120]:
		var v=Vector3.ZERO
		for i in int(hz*2.0/15):
			v=p.ground_velocity(v,goal,1.0/hz)
		assert(v.length()>8 and v.length()<8.9)
		if hz==30: reference=v
		else: assert(reference.distance_to(v)<.001)
		var diagonal=Vector3(1,0,1).normalized()*8.9
		for i in int(hz*.4):
			v=p.ground_velocity(v,diagonal,1.0/hz)
			assert(v.length()<8.91)
		assert(v.is_equal_approx(diagonal))
		for i in ceili(hz*.12): v=p.ground_velocity(v,Vector3.ZERO,1.0/hz)
		assert(v.length()<.1)
	print("PASS takeoff, diagonal reversal and release at 30, 60 and 120 Hz")
	# Air momentum is preserved on release and steering is rate-limited.
	for hz in [30,60,120]:
		var v=goal
		for i in roundi(hz*.2): v=p.air_velocity(v,Vector3.ZERO,1.0/hz,false,false)
		assert(absf(v.length()-7.5)<.001)
		v=goal
		for i in roundi(hz*.2): v=p.air_velocity(v,-goal,1.0/hz,true,false)
		assert(absf(v.z+8.2)<.001)
		v=goal
		for i in roundi(hz*.2): v=p.air_velocity(v,-goal,1.0/hz,false,true)
		assert(absf(v.z+4.5)<.001)
	print("PASS air braking, glide steering and protected leaps at 30, 60 and 120 Hz")
	# Low cover just off the centre ray must also prevent standing up.
	ramp.rotation.x=0
	p.position=start+Vector3.UP*.04
	p.reset_traversal()
	await physics_frame
	var duck=game.controls.sample(dt)
	duck.crouch_held=true
	for i in 10: p.move_scout(dt,duck)
	var beam=game.raid.forest.solid(p.position+Vector3(.29,1.49,0),Vector3(.12,.24,2),false)
	await physics_frame
	assert(game.raid.ray(p.position+Vector3.UP,p.position+Vector3.UP*1.84).is_empty())
	assert(not p.can_stand())
	p.move_scout(dt,game.controls.sample(dt))
	assert(p.low and is_equal_approx(p.shape.shape.height,1.18))
	beam.queue_free()
	await physics_frame
	p.move_scout(dt,game.controls.sample(dt))
	assert(not p.low and is_equal_approx(p.shape.shape.height,1.75))
	print("PASS off-centre ceiling and crouch release")
	p.jump_buffer=.1
	p.kick_time=.2
	p.parkour.roll=.3
	p.velocity=goal
	p.reset_traversal()
	assert(p.jump_buffer==0 and p.kick_time==0 and p.parkour.roll==0 and p.velocity==Vector3.ZERO and not p.gliding)
	print("PASS forced reposition clears old traversal state")
	game.queue_free()
	await process_frame
	quit()
