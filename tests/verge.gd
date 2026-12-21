extends SceneTree
const Verge=preload("res://scripts/art/verge.gd")

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	root.size=Vector2i(960,540)
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://verge.json"
	game.deploy()
	await physics_frame
	game.set_physics_process(false)
	var r=game.raid
	var w=r.forest
	var camera=r.player.camera
	var beds=w.lod.filter(func(node): return node.name.begins_with("Verge_"))
	assert(beds.size()==Verge.BEDS.size())
	w.detail(false)
	var count=0
	for i in beds.size():
		var bed=beds[i]
		var batch=bed.multimesh
		assert(batch.visible_instance_count==2 and bed.material_override==w.leaves)
		assert(batch.mesh.get_aabb().end.y<1.)
		for j in batch.instance_count:
			# The headless renderer returns identity on MultiMesh readback.
			var t=Verge.pose(Verge.BEDS[i][j+1],j)
			var pt=t.origin
			var q=w.flat(pt)
			var dist=w.Trail.trail(q)
			for target in w.PLACES.values()+w.EXITS+w.SPAWNS:
				dist=minf(dist,q.distance_to(Geometry2D.get_closest_point_to_segment(q,Vector2.ZERO,target)))
			assert(dist>2.6 and t.basis.y.normalized().y>.88)
			assert(not r.ray(pt+Vector3.UP*3,pt))
			for c in w.caches: assert(pt.distance_to(c.object.position)>1.25)
			for bush in r.stealth.patches: assert(pt.distance_to(bush)>2.25)
			if i<2:
				var centre=pt+Vector3.UP*.45
				var view=camera.unproject_position(centre)/camera.get_viewport().get_visible_rect().size
				assert(view.y>.55 and view.y<.82 and (view.x<.25 if i==0 else view.x>.68))
				assert(not r.ray(camera.global_position,centre))
			count+=1
	w.detail(true)
	for bed in beds: assert(bed.multimesh.visible_instance_count==-1)
	print("PASS ",count," plant positions, South Approach sightlines and both detail settings")
	game.queue_free()
	await process_frame
	quit()
