extends SceneTree
# Run with a real rendering driver and -- --test-profile. No personal save writes.
var game
func _initialize():
	if not "--test-profile" in OS.get_cmdline_user_args():
		quit(2)
		return
	start.call_deferred()

func start():
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.menus.change("Title")
	await shot("title")
	game.menus.change("How to play")
	await shot("guide")
	game.menus.change("Field tips")
	await shot("tips")
	game.menus.change("Treehouse")
	await shot("home")
	var packed=game.profile.data.kit
	game.profile.data.kit={"Rifle":1,"Pistol":1,"Helmet":1,"Pack":1,"Vest":1}
	game.menus.change("Wardrobe")
	game.menus.try_style("Coat","Honey")
	game.menus.try_style("Pattern","Bandit")
	game.menus.try_style("Outfit","Night watch")
	await shot("wardrobe")
	game.menus.turn_around()
	await shot("kit")
	game.profile.data.kit=packed
	game.back()
	game.menus.change("Workshop")
	await shot("workshop")
	game.menus.preview_gun="Rifle"
	var previous=game.profile.data.kit.duplicate()
	for part in Catalog.PARTS: game.profile.data.kit[part]=1
	game.menus.refresh()
	await shot("fitted")
	game.menus.change("Blueprints")
	await shot("plans")
	game.profile.data.kit=previous
	game.menus.change("Walk")
	await shot("walk")
	game.walk.visit(4)
	game.walk.start_round()
	await shot("practice")
	game.walk.back()
	game.walk.back()
	game.menus.change("Storage")
	await shot("storage")
	game.menus.change("Deploy")
	await shot("deploy")
	game.deploy()
	await physics_frame
	await shot("hud")
	for label in ["close","wide","standard"]:
		game.controls.taps.camera=true
		for j in 22: await physics_frame
		await shot(label)
	var p=game.raid.player
	var spawn=p.position
	var route=game.raid.forest.high_paths[1]
	var tree=Oakwood.at(route[3])
	var inward=(tree-route[0]).slide(Vector3.UP).normalized()
	p.position=route[0]+inward*.46
	p.position.y=Oakwood.height(p.position.x,p.position.z)+.15
	p.yaw=atan2(-inward.x,-inward.z)
	Input.action_press("forward")
	Input.action_press("jump")
	for i in 32: await physics_frame
	Input.action_release("forward")
	Input.action_release("jump")
	p.yaw+=1.05
	await shot("climb")
	p.grip.stop(p)
	p.position=spawn
	p.yaw=0
	p.stamina=p.traits[3]
	game.menus.change("Layout")
	await shot("editor")
	game.menus.change("Map")
	await shot("map")
	game.menus.change("Pack")
	await shot("pack")
	game.menus.change("")
	game.raid.player.position=Oakwood.at(Vector2(10,65))+Vector3.UP*.1
	game.raid.player.pitch=-.17
	game.raid.toast_time=0
	for i in 14: await physics_frame
	await shot("course")
	p.position=Oakwood.at(Vector2(-44,68))+Vector3.UP*.12
	p.pitch=-.24
	await shot("village")
	game.raid.sky.offset=0
	game.raid.clock.elapsed=90
	for i in 38: await physics_frame
	await shot("rain")
	p.position=Oakwood.at(Vector2(-44,46))+Vector3.UP*.16
	p.pitch=-.12
	await shot("cellar")
	game.raid.clock.elapsed=0
	game.raid.player.position=Oakwood.at(Vector2(17,61))+Vector3.UP*.2
	game.raid.contextual()
	game.raid.interact()
	game.raid.clock.elapsed=27
	await shot("bird")
	game.raid.player.position=Oakwood.at(Vector2(81,-57))+Vector3.UP*.15
	await shot("ridge")
	game.raid.player.position=Oakwood.at(Vector2(17,61))+Vector3.UP*.2
	game.raid.clock.elapsed=1630
	game.raid.clock.arrival=1660
	await shot("night")
	game.raid.milestones(1430)
	game.raid.player.position=Oakwood.at(Vector2(0,-41))+Vector3.UP*.15
	game.raid.player.pitch=-.05
	await shot("queen")
	p.position=Oakwood.at(Vector2(17,61))+Vector3.UP*.16
	game.raid.clock.elapsed=30
	game.raid.forest.cycle(30,p.position)
	game.raid.end("Extracted")
	game.raid.ending=1.52
	await shot("lift")
	quit()

func shot(id):
	for i in (11 if id in ["title","home","deploy"] else 4): await process_frame
	await RenderingServer.frame_post_draw
	var path="user://"+id+".png"
	root.get_texture().get_image().save_png(path)
	print(ProjectSettings.globalize_path(path),"  draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"  primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
