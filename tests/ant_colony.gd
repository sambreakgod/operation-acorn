extends SceneTree

const Colony=preload("res://scripts/world/ant_colony.gd")
var failures=0
var samples=0
var raid
var body=PhysicsShapeQueryParameters3D.new()
var space

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(ok,line):
	if not ok:
		printerr("FAIL ",line)
		failures+=1

func walk(a,b):
	for i in ceili(a.distance_to(b)*2)+1:
		var point=a.move_toward(b,i*.5)
		body.transform.origin=point+Vector3.UP*.94
		var floor_hit=raid.ray(point+Vector3.UP*.15,point+Vector3.DOWN*.15)
		var roof_hit=raid.ray(point+Vector3.UP*2,point+Vector3.UP*8)
		if not floor_hit or not roof_hit or not space.intersect_shape(body).is_empty():
			check(false,"Blocked passage, open ceiling or gap at "+str(point))
			return
		samples+=1

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://ant-colony-test.json"
	game.deploy(2)
	game.set_physics_process(false)
	raid=game.raid
	await physics_frame
	space=raid.player.get_world_3d().direct_space_state
	body.shape=raid.player.shape.shape
	body.collision_mask=1
	var center=Colony.CENTER
	var meshes=0
	var triangles=0
	for node in raid.forest.get_children():
		if node is MeshInstance3D and node.position==center and node.visibility_range_end>=54:
			meshes+=1
			triangles+=node.mesh.surface_get_array_len(0)/3
	check(meshes==2 and triangles>0 and triangles<=15000,"Two bounded colony meshes")
	check(Colony.contains(center) and not Colony.contains(center+Vector3.UP*20),"Underground location only")
	for s in [-1,1]:
		var end=center+Vector3.BACK*s*37
		var fork=center+Vector3.BACK*s*18
		walk(end,fork)
		for flank in [-1,1]:
			var side=Vector3.RIGHT*flank
			walk(fork,fork+side*9)
			walk(fork+side*9,center+side*9)
		check(raid.blocked(fork+Vector3.UP,center+Vector3.UP),"Island blocks shots")
		check(raid.blocked(fork+Vector3.RIGHT*9+Vector3.UP,fork+Vector3.RIGHT*14+Vector3.UP),"Outer wall stops the player")
	for side in [Vector3.LEFT,Vector3.RIGHT]:
		walk(center+side*9,center+side*1.7)
		raid.player.position=center+side*1.7
		raid.contextual()
		check(raid.near and raid.near.object.position.distance_to(center)<1,"Loot reachable from either lane")
	walk(center+Vector3.BACK*5,center+Vector3.BACK*1.7)
	print(samples," clear route samples, ",triangles," static triangles, ",failures," failures")
	quit(failures)
