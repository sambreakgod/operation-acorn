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
	game.profile.path="user://patrol-test.json"
	game.deploy()
	game.set_physics_process(false)
	var raid=game.raid
	var ground=Vector3(0,88,0)
	raid.forest.solid(ground-Vector3.UP*.2,Vector3(24,.4,140),false)
	raid.player.position=ground
	raid.player.rotation.y=0
	raid.player.view(0)
	var unit=raid.spawn("Ant",ground+Vector3(0,.1,45))
	assert(not raid.player.camera.is_position_in_frustum(unit.center()))
	for i in 25:
		await physics_frame
		unit.velocity=Vector3.DOWN
		unit.move_and_slide()
	assert(unit.is_on_floor())
	var origin=unit.position
	var withheld=0
	for i in 60:
		await physics_frame
		unit.velocity=Vector3(3,-.38,0)
		unit.advance_patrol()
		if unit.patrol_ticks: withheld+=1
		assert(unit.patrol_ticks<3 and unit.is_on_floor())
	assert(withheld>=39)
	unit.seen=true
	await physics_frame
	unit.velocity=Vector3(3,-.38,0)
	unit.advance_patrol()
	assert(unit.patrol_ticks==0 and absf(unit.position.x-origin.x-3.05)<.01)
	unit.seen=false
	unit.position=ground+Vector3(0,.001,-45)
	assert(raid.player.camera.is_position_in_frustum(unit.center()))
	for i in 10:
		await physics_frame
		unit.velocity=Vector3(3,-.38,0)
		unit.advance_patrol()
		assert(unit.patrol_ticks==0)
	assert(absf(unit.position.x-.5)<.01)
	print("PASS offscreen patrol distance and full-rate visible or alert movement")
	game.queue_free()
	await process_frame
	quit()
