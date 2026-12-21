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
	game.profile.path="user://lighting-check.json"
	game.menus.profile=game.profile
	game.deploy()
	game.set_physics_process(false)
	var r=game.raid
	var p=r.player
	var w=r.forest
	var pond=w.pond_fx
	await physics_frame
	var model=p.model
	var weapons=preload("res://scripts/art/weapon.gd")
	var stock=weapons.mesh_for("Rifle",{})
	var fitted=weapons.mesh_for("Rifle",{"Grip":1,"Sight":1})
	check(stock==weapons.mesh_for("Rifle",{}) and fitted!=stock,"gun geometry reused with distinct attachments")
	check(fitted==weapons.mesh_for("Rifle",{"Sight":1,"Grip":1}),"attachment order does not cause another bake")
	var sights=preload("res://scripts/art/sight_view.gd").new()
	p.camera.add_child(sights)
	sights.present(p.camera,"Rifle",{},1,0)
	var plain=sights.mesh
	sights.present(p.camera,"Rifle",{"Sight":1},1,0)
	check(plain!=sights.mesh,"optic has a distinct mesh")
	sights.present(p.camera,"Precision",{},1,0)
	sights.present(p.camera,"Rifle",{},1,0)
	check(sights.mesh==plain,"aiming after swap reuses the correct mesh")
	sights.queue_free()
	var data=model.tail.mesh.surface_get_arrays(0)
	check(data[Mesh.ARRAY_TEX_UV].size()==data[Mesh.ARRAY_VERTEX].size(),"fur follows whole brush")
	model.face.pose(.2,2.86,"idle",0)
	check(model.face.eyes.scale.y<.1,"blink")
	model.face.pose(.2,3.2,"aim",0)
	check(model.face.eyes.scale.y>.75 and model.face.focus>.8,"eyes reopen and focus")
	model.face.pose(.2,4.0,"lift",0)
	check(model.face.surprise>.8,"lift expression")
	var original=w.daylight.sky_top_color
	w.cycle(1660,p.position)
	check(w.daylight.sky_top_color.v<original.v,"sky dims at night")
	for high in [false,true]:
		w.detail(high)
		check(w.lod.all(func(c): return c.multimesh.visible_instance_count<=c.multimesh.instance_count),"valid vegetation density")
	pond.tick(p,.016)
	check(not pond.wet and pond.drops.size()==2,"dry at spawn")
	p.position=pond.CENTER+Vector3.DOWN
	pond.tick(p,.1)
	check(pond.wet and pond.drops[0].visible,"splash on entry")
	p.velocity=Vector3.RIGHT*3
	p.position.x+=1
	pond.tick(p,.34)
	check(pond.next==0 and pond.rings[1].x==1,"wake follows player")
	p.position=pond.CENTER+Vector3.DOWN*18
	pond.tick(p,.11)
	check(not pond.wet and pond.material.get_shader_parameter("reflected")==0,"underground dry")
	p.position=w.beacons[0].position+Vector3.RIGHT
	pond.tick(p,2.1)
	check(pond.drops.all(func(d):return not d.visible),"spray expires")
	r.contextual()
	r.interact()
	r.end("Extracted")
	for k in [0,.2,.5,.84,1]:
		r.ending=r.flight.DURATION*(1-k)
		r.flight.frame(r,.016)
		check(p.camera.is_position_in_frustum(p.position) and p.camera.is_position_in_frustum(r.bird.position),"both riders framed at "+str(k))
	print(passed," passed / ",errors," failed")
	quit(errors)
