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

func start():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://clear-view-test.json"
	game.deploy()
	game.set_physics_process(false)
	var r=game.raid
	var w=r.forest
	var p=r.player
	# Isolate the orbit from procedurally placed scenery.
	var base=Vector3(0,80,0)
	var wall=w.solid(base+Vector3(0,1.5,1.2),Vector3(12,5,.2))
	await physics_frame
	var cover=w.sight_materials[0]
	check(w.terra.material_override not in w.sight_materials,"terrain stays opaque")
	check(w.oak_meshes[0].surface_get_material(0) in w.sight_materials,"trunks use clearance")
	check(w.leaves in w.sight_materials,"foliage uses clearance")
	check(w.get_children().any(func(n): return n is MeshInstance3D and n.material_override==cover and n.position.y==-20),"cave walls")
	check(w.get_children().any(func(n): return n is MeshInstance3D and n.material_override==cover and n.position.y==54),"treetop scenery")
	for mode in 3:
		for side in [-1,1]:
			game.profile.data.camera=mode
			p.shoulder=side
			p.position=base
			p.rotation.y=0
			p.pitch=0
			p.camera_arm=1
			p.view(0)
			check(p.camera.position.z<.85 and p.camera.position.z>0,"camera retracts before rear wall")
			check(cover.get_shader_parameter("clearance").x>p.camera.position.z,"near wall protrusions clear")
			p.rotation.y=PI
			for i in 60: p.view(.016)
			check(p.camera_arm>.999 and p.model.visible,"return to third person")
			check(cover.get_shader_parameter("clearance").x<p.camera.position.z,"front cover remains visible")
			p.zoom=1
			p.view(.016)
			check(cover.get_shader_parameter("clearance").x<0 and p.sights.visible,"no cut through aimed wall")
			p.zoom=0
			p.position.z=.91
			p.rotation.y=0
			p.camera_arm=1
			p.view(.016)
			check(p.camera.position.z<.18,"initial overlap cannot put lens through wall")
	check(r.blocked(base+Vector3.UP,wall.position+Vector3.BACK),"cover still blocks shots")
	for point in [Oakwood.at(Vector2(0,-5.65)),Vector3(2.49,-20,42.5),Vector3(-3.4,54,56.95)]:
		p.position=point
		for angle in 24:
			p.rotation.y=angle*TAU/24
			p.view(.016)
			var focal=p.global_position+Vector3.UP*p.pivot_height
			check(not r.ray(focal,p.camera.global_position),"orbit stays on player side "+str(point))
	print(passed," passed / ",errors," failed")
	quit(errors)
