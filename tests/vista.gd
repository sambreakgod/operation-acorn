extends SceneTree

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	seed(352)
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.menus.change("Title")
	await capture("title")
	var sq=game.squad
	sq.enter(0)
	var sample={"step":1,"phase":"recover","timer":212,"kills":4,"players":[],"bugs":[{"id":1,"x":-3,"z":-1,"yaw":0,"kind":2,"hp":120}], "boxes":[{"x":5,"z":3,"taken":false},{"x":-12,"z":5,"taken":false},{"x":0,"z":-13,"taken":false}]}
	for i in 3:
		sample.players.append({"id":i,"x":i*3-2,"z":8-i*2,"hp":100,"yaw":0,"run":false,"shots":0,"tx":0,"tz":0,"ammo":18,"delay":0,"reload":0,"revive":0})
	sq.receive(sample)
	sq.animate(.05)
	await capture("squad")
	sample.phase="hold"
	sample.timer=5
	sample.step=2
	sq.receive(sample)
	sq.animate(.05)
	sq.cleanup()
	game.menus.change("Treehouse")
	game.menus.change("Crafting")
	await capture("crafting")
	game.menus.change("Storage")
	game.menus.change("Mastery")
	await capture("mastery")
	game.deploy()
	await physics_frame
	game.set_physics_process(false)
	var r=game.raid
	var w=r.forest
	var lens=Camera3D.new()
	var sky=w.skyline
	assert(sky.litter.size()>0 and not sky.stars.visible)
	assert(w.terra.material_override.get_shader_parameter("terrain"))
	for high in [true,false]:
		w.detail(high)
		assert(sky.litter[0].visibility_range_end==(34 if high else 16))
	await capture("trail")
	var p=r.player
	p.loaded[p.weapon]=1
	p.reload()
	p.busy=p.action_duration*.4
	var stag=r.spawn("Stag",Oakwood.at(Vector2(-2,64))+Vector3.UP*.15)
	stag.target=p
	stag.windup=.21
	p.timing.warn(r)
	game.hud.queue_redraw()
	await capture("combat")
	game.hud.hide()
	r.add_child(lens)
	lens.current=true
	lens.far=650
	lens.fov=58
	lens.global_position=Vector3(32,70,46)
	lens.look_at(Vector3(-20,33,-90))
	w.cycle(1490,lens.global_position)
	await capture("ridge")
	w.cycle(1690,lens.global_position)
	sky.update(lens.global_position,1.,0.)
	assert(sky.stars.visible)
	lens.look_at(Vector3(-20,88,-90))
	await capture("stars")
	sky.update(Vector3.DOWN*20,1.,0.)
	assert(not sky.stars.visible)
	game.queue_free()
	await process_frame
	quit()

func capture(id):
	for i in 4: await process_frame
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var picture=root.get_texture().get_image()
	if picture.save_jpg(OS.get_environment("RUNNER_TEMP")+"/oakwood-"+id+".jpg",.88)!=OK:
		quit(1)
