extends SceneTree

var errors=0
var forest=Oakwood.new()

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func probe(label,start,end,expected):
	var ray=PhysicsRayQueryParameters3D.create(start,end)
	var hit=forest.get_world_3d().direct_space_state.intersect_ray(ray)
	var actual=hit.collider.get_meta("surface","untagged") if hit else "miss"
	if actual!=expected:
		printerr("FAIL ",label," expected ",expected,", got ",actual)
		errors+=1

func run():
	root.add_child(forest)
	forest.setup(false)
	preload("res://scripts/world/levels.gd").new().build(forest)
	preload("res://scripts/world/barricades.gd").new().build(forest)
	preload("res://scripts/world/strongrooms.gd").new().build(forest)
	await physics_frame
	var spawn=Oakwood.at(Oakwood.SPAWNS[0])
	probe("forest floor",spawn+Vector3.UP*2,spawn-Vector3.UP,"soil")
	probe("oak trunk",Vector3(0,2,7),Vector3(0,2,0),"wood")
	var branch=get_first_node_in_group("limb").global_position
	probe("branch",branch+Vector3.UP,branch,"wood")
	var log_top=Oakwood.at(Oakwood.PLACES["The Fallen Log"])
	probe("fallen log",log_top+Vector3.UP*5,log_top,"wood")
	var cover=Oakwood.at(Vector2(-4,61))+Vector3.UP
	probe("barricade",cover+Vector3.BACK,cover,"wood")
	var cell=Oakwood.at(Oakwood.PLACES["Scrap Heap"]+Vector2(6,0))
	probe("battery",cell+Vector3.UP*6,cell,"metal")
	var crystal=Oakwood.at(Oakwood.PLACES["Queen's Hollow"]+Vector2(10,0))
	probe("crystal",crystal+Vector3.UP*7,crystal,"stone")
	var pumpkin=Oakwood.at(Vector2(0,119))
	probe("pumpkin",pumpkin+Vector3.UP*8,pumpkin,"leaf")
	probe("upper deck",Vector3(1,55,-56),Vector3(1,53,-56),"wood")
	probe("cavern floor",Vector3(1,-19,-56),Vector3(1,-21,-56),"stone")
	var door=Oakwood.at(Oakwood.DENS.Honeybell)+Vector3(0,1.65,-3.2)
	probe("vault",door+Vector3.BACK,door,"metal")
	print("Impact surface errors: ",errors)
	quit(1 if errors else 0)
