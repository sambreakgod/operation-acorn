extends SceneTree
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

func click(ui,prefix):
	for node in ui.frame.get_children():
		if node is Button and node.text.begins_with(prefix):
			node.pressed.emit()
			return true
	return false

func start():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://levels-test.json"
	game.menus.profile=game.profile
	game.menus.change("Deploy")
	game.menus.choose_entry(1)
	for b in game.menus.frame.get_children():
		if b is Button and b.text.begins_with("DEPLOY"):
			b.pressed.emit()
			break
	game.set_physics_process(false)
	var r=game.raid
	var p=r.player
	var world=r.levels
	check(world.layer(p.position)==1 and p.position.distance_to(r.supply.position)<6,"direct treetop deployment")
	check(r.forest.caches.filter(func(entry): return entry.place=="Forward supply").size()==1,"single opening crate")
	await physics_frame
	var body=PhysicsShapeQueryParameters3D.new()
	body.shape=p.shape.shape
	body.collision_mask=1
	var space=p.get_world_3d().direct_space_state
	for gate in world.pads:
		if not gate.target: continue
		print("Lift ",gate.p," to ",gate.dest)
		p.position=gate.p+Vector3.UP*.35
		r.contextual()
		check(r.gate==gate and r.near==null,"lift priority")
		r.interact()
		check(world.layer(p.position)==gate.target,"arrival level")
		game.menus.change("Map")
		check(game.hud.chart==gate.target,"map follows lift")
		var finger=InputEventScreenTouch.new()
		finger.pressed=true
		finger.position=game.hud.tab_box(0).get_center()
		game._input(finger)
		check(game.show_map and game.hud.chart==0,"tap tab without closing")
		game.back()
		r.contextual()
		r.interact()
		check(p.position.distance_to(gate.p)<.5,"return")
		body.transform.origin=p.position+Vector3.UP*.94
		check(space.intersect_shape(body).is_empty(),"clear ground landing "+str(gate.p))
	for level in [1,2]:
		for edge in world.routes(level):
			var a=world.center(edge[0])
			var b=world.center(edge[1])
			var start=Vector3(a.x,world.HEIGHT[level],a.y)
			var end=Vector3(b.x,world.HEIGHT[level],b.y)
			var ok=true
			for j in int(a.distance_to(b))+1:
				var point=start.move_toward(end,j)
				body.transform.origin=point+Vector3.UP*.94
				if not space.intersect_shape(body).is_empty() or not r.ray(point+Vector3.UP*.2,point-Vector3.UP*.1):
					printerr("Obstruction or gap ",point)
					ok=false
					break
			check(ok,"walkable route "+str(edge))
		p.position=Vector3(0,world.HEIGHT[level],18)
		var count=r.enemies.size()
		world.update(r,.016)
		world.update(r,.016)
		check(r.enemies.size()==count+1,"guard appears only once")
		p.position+=Vector3(-4,0,5.6)
		r.contextual()
		check(r.near and r.near.place==world.ROOMS[level-1][4],"treasure reachable")
	game.profile.finish("Abandoned",0)
	game.return_home()
	game.deploy(2)
	await physics_frame
	r=game.raid
	check(r.levels.layer(r.player.position)==2 and r.player.position.distance_to(r.supply.position)<6,"direct underground deployment")
	for step in 30: r.tick(.016,game.controls.sample(.016))
	check(r.player.is_on_floor() and r.location=="Burrow Gate" and r.sky.sheltered,"sheltered start")
	print(passed," passed / ",errors," failed")
	quit(errors)
