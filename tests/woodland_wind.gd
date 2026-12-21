extends SceneTree

const DT=1./60.

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check_weights(w):
	var grass=Woodland.cluster(2).surface_get_arrays(0)
	for i in grass[Mesh.ARRAY_VERTEX].size():
		var point=grass[Mesh.ARRAY_VERTEX][i]
		var uv=grass[Mesh.ARRAY_TEX_UV][i]
		assert(uv.x==1. and uv.y>=0. and uv.y<=1.)
		assert((point.y<0.)==(uv.y==0.))
	for mesh in w.oak_meshes+w.far_meshes:
		var arrays=mesh.surface_get_arrays(0)
		var weights=arrays[Mesh.ARRAY_TEX_UV]
		var vertices=arrays[Mesh.ARRAY_VERTEX]
		assert(vertices.size()==weights.size())
		var moving=0
		for i in weights.size():
			assert(weights[i].x==0. and weights[i].y>=0. and weights[i].y<=1.)
			if vertices[i].y<1.6: assert(weights[i].y==0.)
			if weights[i].y>.95: moving+=1
		assert(moving>=24)

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://wind-test.json"
	game.deploy()
	game.set_physics_process(false)
	await physics_frame
	var r=game.raid
	var w=r.forest
	var p=r.player
	var sky=r.sky
	check_weights(w)
	assert(w.bark.get_shader_parameter("oak"))
	assert(w.leaves.get_shader_parameter("foliage"))
	sky.offset=0.
	r.clock.elapsed=1.
	sky.tick(r,DT)
	var calm=w.leaves.get_shader_parameter("airflow")
	assert(calm.z==0. and calm==w.bark.get_shader_parameter("airflow"))
	p.position.x+=.14
	sky.tick(r,DT)
	assert(w.leaves.get_shader_parameter("wake").x<-.1)
	assert(w.leaves.get_shader_parameter("scout")==p.position)
	for i in 60: sky.tick(r,DT)
	assert(sky.wake.length()<.001)
	p.position.x+=20.
	sky.tick(r,DT)
	assert(sky.wake.is_zero_approx())
	r.clock.elapsed=115.
	sky.tick(r,DT)
	var storm=w.leaves.get_shader_parameter("airflow")
	assert(storm.z>.8 and storm==w.bark.get_shader_parameter("airflow"))
	assert(storm.x>calm.x)
	r.profile.data.options.Shake=0
	sky.tick(r,DT)
	assert(w.bark.get_shader_parameter("airflow").w<storm.w)
	for autumn in [true,false]:
		w.set_autumn(autumn)
		sky.tick(r,DT)
		assert(w.leaves.get_shader_parameter("autumn")==autumn)
		assert(w.drift.palette==(w.drift.AUTUMN if autumn else w.drift.SUMMER))
	# A roof and a bough both stop rain. Only the bough sheds leaves.
	var roof=w.solid(Vector3(0,26,65),Vector3(4,.3,4))
	p.position=Vector3(0,22,65)
	await physics_frame
	sky.next_probe=0
	sky.tick(r,DT)
	assert(sky.sheltered and not sky.canopy and not w.drift.node.visible)
	roof.get_child(0).add_to_group("limb")
	sky.next_probe=0
	sky.tick(r,DT)
	assert(sky.canopy and w.drift.node.visible and not sky.drops.visible)
	print("PASS anchored blades, flexible shoots, wind, passing feet, weather, season and shelter")
	game.queue_free()
	await process_frame
	quit()
