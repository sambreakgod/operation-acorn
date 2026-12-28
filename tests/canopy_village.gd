extends SceneTree

# Probe the playable map with the standing scout's actual capsule. The turn
# inside each hut passes around the central cache in either direction.
const Village=preload("res://scripts/world/canopy_village.gd")
var failed=0
var checked=0

func _initialize():
	if not "--test-profile" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(ok,what):
	checked+=1
	if not ok:
		printerr("FAIL ",what)
		failed+=1

func clear(r,body,a,b):
	var space=r.get_world_3d().direct_space_state
	var steps=ceili(a.distance_to(b)/.22)
	for i in steps+1:
		var point=a.lerp(b,i/float(steps))
		body.transform.origin=point+Vector3.UP*.91
		if not space.intersect_shape(body,1).is_empty(): return false
		if not r.ray(point+Vector3.UP*.12,point-Vector3.UP*.1): return false
	return true

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://village-test.json"
	game.deploy()
	game.set_physics_process(false)
	await physics_frame
	var r=game.raid
	var body=PhysicsShapeQueryParameters3D.new()
	body.shape=r.player.shape.shape
	body.collision_mask=1
	var count=0
	for i in Village.STALLS:
		var c=r.levels.center(i)
		for x in Village.STALLS[i]:
			var p=Vector3(c.x+x,54,c.y-5)
			var towards_center=Vector3.LEFT*signf(x)
			var a=p+Vector3.BACK
			var b=a+towards_center*1.05
			var d=p+towards_center*1.05
			check(clear(r,body,p+Vector3.BACK*4,a),"front entrance %s"%p)
			check(clear(r,body,a,b) and clear(r,body,b,d),"inside corner %s"%p)
			check(clear(r,body,d,p+towards_center*4),"side exit %s"%p)
			var h=p+Vector3.UP*1.37
			check(not r.ray(h,h-towards_center*2.45).is_empty(),"outer wall blocks fire %s"%p)
			check(not r.ray(h,h+Vector3.FORWARD*2.45).is_empty(),"rear wall blocks fire %s"%p)
			check(r.ray(h,h+Vector3.BACK*3.5).is_empty(),"sight line through front %s"%p)
			check(r.ray(h,h+towards_center*3.5).is_empty(),"sight line through side %s"%p)
			count+=1
	check(count==7,"seven huts")
	var cables=Carve.new()
	var clear_span=true
	for pair in r.levels.routes(1):
		var a=r.levels.center(pair[0])
		var b=r.levels.center(pair[1])
		var direction=(b-a).normalized()
		var along=Vector3(direction.x,0,direction.y)
		var side=along.cross(Vector3.UP)
		var start=cables.v.size()
		Village.suspension(cables,along,side,a.distance_to(b)-16,a.y==-56 and b.y==-56)
		for j in range(start,cables.v.size()):
			if absf(cables.v[j].dot(side))<2.5: clear_span=false
	check(cables.v.size()>0 and cables.v.size()<18000,"cable budget under 6,000 triangles across the canopy")
	check(clear_span,"swing path and breakable boards stay visible")
	print(checked," canopy checks / ",failed," failures")
	quit(failed)
