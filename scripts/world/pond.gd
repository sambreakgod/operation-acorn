extends RefCounted

const CENTER=Vector3(43,-.66,25)
var material=ShaderMaterial.new()
var reflection
var lens
var water
var drops=[]
var rings=[Vector3(0,0,5),Vector3(0,0,5)]
var next=0
var nearby=false
var delay=0.0
var wet=false
var interval=0.0
var economy=0

func detail(level):
	economy=level
	delay=0.
	if economy>=2:
		material.set_shader_parameter("reflected",0.)
		if reflection: reflection.render_target_update_mode=SubViewport.UPDATE_DISABLED


func build(w):
	var disk=Carve.new()
	for i in 72:
		disk.tri(Vector3.ZERO,Vector3.RIGHT.rotated(Vector3.UP,i*TAU/72)*10.57,Vector3.RIGHT.rotated(Vector3.UP,(i+1)*TAU/72)*10.57,"ffffff")
	water=disk.attach(w,CENTER,86)
	material.shader=preload("res://assets/pond.gdshader")
	water.material_override=material
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spray=Carve.new()
	for j in 12:
		var axis=Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
		var tip=axis*(.32+.17*sin(j*8))+Vector3.UP*(.17+.29*absf(cos(j*6.7)))
		spray.beam(tip-axis*.04-Vector3.UP*.14,tip,.049,.016,"cbfff8",5)
		spray.oval(tip+Vector3.UP*.1,Vector3.ONE*.038,"f5fff5",5,3)
	var mesh=spray.bake()
	for i in 2:
		var burst=MeshInstance3D.new()
		burst.mesh=mesh
		burst.material_override=Carve.paint
		burst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(burst)
		burst.hide()
		drops.append(burst)

# Only the distant oak silhouettes are reflected. Mirroring their transforms
# in an isolated world avoids recursive water, terrain and a second raid render.
func mirror(w):
	reflection=SubViewport.new()
	reflection.own_world_3d=true
	reflection.render_target_update_mode=SubViewport.UPDATE_DISABLED
	w.add_child(reflection)
	lens=Camera3D.new()
	reflection.add_child(lens)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	lens.environment=env
	var batches=[[],[],[]]
	for i in w.trees.size():
		var tree=w.trees[i]
		var pos=Oakwood.at(tree[0])
		if pos.distance_squared_to(CENTER)>56*56: continue
		pos.y=2*CENTER.y-pos.y
		var size=Vector3(tree[1],-maxf(1,tree[1]*.4),tree[1])
		batches[i%3].append(Transform3D(Basis().scaled(size),pos))
	for i in 3:
		if batches[i].is_empty(): continue
		var batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=w.far_meshes[i]
		batch.instance_count=batches[i].size()
		for j in batches[i].size(): batch.set_instance_transform(j,batches[i][j])
		var node=MultiMeshInstance3D.new()
		node.multimesh=batch
		reflection.add_child(node)
	material.set_shader_parameter("canopy",reflection.get_texture())

func tick(p,dt):
	var w=p.raid.forest
	var local=p.position-CENTER
	var radius=Vector2(local.x,local.z).length()
	var near=radius<30 and absf(local.y)<16
	if local.length_squared()>86*86 and not nearby and rings[0].z>2 and rings[1].z>2: return
	nearby=near
	var night=smoothstep(1450,1620,p.raid.clock.sky_time())
	material.set_shader_parameter("night",night)
	material.set_shader_parameter("sky",w.env.background_color)
	material.set_shader_parameter("reflected",1.0-smoothstep(21,30,radius) if near and economy<2 else 0.0)
	delay-=dt
	if near and economy<2 and DisplayServer.get_name()!="headless":
		if not reflection: mirror(w)
		if delay<=0:
			var high=w.light.shadow_enabled
			delay=.047 if high else (.2 if economy==1 else .10)
			var h=156 if high else (64 if economy==1 else 90)
			var frame=p.camera.get_viewport().get_visible_rect().size
			reflection.size=Vector2i(roundi(h*frame.x/maxf(1,frame.y)),h)
			lens.environment.background_color=w.env.background_color
			lens.environment.ambient_light_energy=.97-.7*night
			lens.transform=p.camera.global_transform
			lens.fov=p.camera.fov
			reflection.render_target_update_mode=SubViewport.UPDATE_ONCE
	var inside=radius<10.45 and local.y<=.04 and local.y> -1.85
	interval-=dt
	if inside and (not wet or (interval<=0 and p.velocity.slide(Vector3.UP).length()>1.2)):
		rings[next]=Vector3(local.x,local.z,0)
		drops[next].position=CENTER+Vector3(local.x,.03,local.z)
		drops[next].rotation.y+=1.8
		next=1-next
		interval=.32
	wet=inside
	for i in 2:
		if rings[i].z>2: continue
		rings[i].z+=dt
		material.set_shader_parameter("ring_a" if i==0 else "ring_b",rings[i])
		var age=rings[i].z/.39
		drops[i].visible=age<1
		if age<1:
			drops[i].scale=Vector3(.36+age,maxf(.01,sin(PI*age)),.36+age)
