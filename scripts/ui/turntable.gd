extends RefCounted

static func show_item(ui,id):
	var pane=SubViewportContainer.new()
	ui.place(pane,838,231,348,157)
	pane.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var viewport=SubViewport.new()
	viewport.own_world_3d=true
	viewport.transparent_bg=true
	viewport.size=Vector2i(348,157)
	pane.add_child(viewport)
	var turn=Node3D.new()
	viewport.add_child(turn)
	var item=MeshInstance3D.new()
	item.mesh=ui.main.raid.forest.displays.inspect_mesh(id)
	turn.add_child(item)
	var bounds=item.get_aabb()
	item.position=-bounds.get_center()
	turn.rotation.y=1.27 if id in Catalog.GUNS else .35
	turn.create_tween().set_loops().tween_property(turn,"rotation:y",TAU,8.0).as_relative()
	var cam=Camera3D.new()
	viewport.add_child(cam)
	cam.position=Vector3(0,1.1,5)
	cam.look_at(Vector3.ZERO)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=maxf(bounds.size.y*1.3+.14,bounds.size.length()*.76)
	cam.current=true
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e6ecff")
	env.ambient_light_energy=.9
	cam.environment=env
	var lamp=DirectionalLight3D.new()
	viewport.add_child(lamp)
	lamp.rotation_degrees=Vector3(-35,-35,0)
