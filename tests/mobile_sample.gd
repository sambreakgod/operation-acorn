extends SceneTree

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	seed(761)
	var start=Time.get_ticks_msec()
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	var ready=Time.get_ticks_msec()
	game.profile=Profile.new()
	game.profile.path="user://mobile-sample.json"
	game.profile.data.options.Shadows=0
	game.profile.data.options.Resolution=70
	game.apply_options()
	game.deploy()
	game.set_physics_process(false)
	print("Main scene ms ",ready-start," deploy ms ",Time.get_ticks_msec()-ready)
	var p=game.raid.player
	p.position=Oakwood.at(Vector2(0,65))
	p.pitch=-.145
	p.yaw=0
	p.rotation.y=0
	p.view(.016)
	game.raid.forest.cycle(0,p.position)
	for i in 10: await process_frame
	print("South approach draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
