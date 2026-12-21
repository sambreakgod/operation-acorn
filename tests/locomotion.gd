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
	game.queue_free()
	await process_frame
	quit()
