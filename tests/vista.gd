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
	game.menus.change("Treehouse")
	game.menus.change("Crafting")
	await capture("crafting")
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
