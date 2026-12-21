extends SceneTree

func _initialize():
	if not "--test-profile" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.menus.change("Title")
	var sq=game.squad
	var s=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("OAK_TEST_DIR")+"/coop.json"))
	var mine=s.players[0]
	var mate=s.players[1]
	var rival=s.players[2]
	for u in [mine,mate,rival]:
		u.merge({"x":4,"y":80,"z":1,"yaw":PI*.5,"run":true},true)
	mine.z=4
	mate.motion=7*256+128
	rival.gun="Rifle"
	rival.reload=18
	sq.start_match(s,0)
	game.set_physics_process(false)
	var arena=sq.arena
	var model=arena.partner
	var bot=arena.units[int(rival.id)]
	arena.interpolate(.016)
	assert(model.action=="roll" and absf(model.phase-.5)<.005)
	assert(bot.visual.action=="reload" and absf(bot.visual.progress-.5)<.04)
	assert(model.position.is_equal_approx(sq.pos(mate)))
	var local=arena.player.model
	for name in ["air","climb","pull","roll","land","vault","kick","dive","reload","sprint"]:
		local.phase=.3
		local.progress=.7
		local.pose(.016,0,name)
		mate.motion=arena.pose_code(local)
		mate.x-=.36
		mate.y+=.1
		rival.reload=0
		rival.x+=.22
		s.step+=1
		sq.match_frame(s)
		for i in 3: arena.interpolate(1./60.)
		assert(model.action==name)
		assert(model.travel.distance_to(Vector3(0,2,-7.2))<.001)
		assert(model.position.is_equal_approx(sq.pos(mate)))
		assert(bot.visual.travel.z>4.3 and bot.visual.travel.z<4.5)
		if name=="reload": assert(absf(model.progress-.7)<.005)
		else: assert(absf(model.phase-.3)<.005)
	# Teleports and old clients must not leave a rolling, climbing or running pose.
	mate.y=10
	mate.erase("motion")
	s.step+=1
	sq.match_frame(s)
	arena.interpolate(.016)
	assert(model.action=="idle" and model.travel.is_zero_approx())
	mate.motion=7*256+120
	mate.z+=.25
	s.step+=1
	sq.match_frame(s)
	for i in 3: arena.interpolate(1./60.)
	var spin=model.travel
	arena.interpolate(.016)
	assert(model.action=="roll" and absf(spin.x)>4. and model.travel==spin)
	for i in 21: arena.interpolate(.016)
	assert(model.action=="idle")
	mate.hp=0
	s.step+=1
	sq.match_frame(s)
	for i in 8: arena.interpolate(.016)
	assert(model.action=="dead" and model.rotation.z>.4)
	mate.hp=55
	mate.erase("motion")
	s.step+=1
	sq.match_frame(s)
	for i in 8: arena.interpolate(.016)
	assert(model.action=="idle" and is_zero_approx(model.rotation.z))
	sq.leave_match()
	await process_frame
	print("PASS shared pose phase, signed velocity, bot reload, late joins and stale packets")
	quit()
