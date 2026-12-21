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
	game.profile.path="user://sights-test.json"
	game.deploy()
	game.set_physics_process(false)
	var r=game.raid
	var p=r.player
	var cmd=game.controls.sample(.016)
	r.forest.solid(Vector3(0,14.9,70),Vector3(24,.2,24))
	p.position=Vector3(0,15,70)
	await physics_frame
	for view in 3:
		game.profile.data.camera=view
		cmd.aim_held=true
		for i in 42: p.tick(.016,cmd)
		check(p.sights.visible and not p.model.visible and p.camera.position.distance_to(Vector3.UP*1.53)<.01,"eye level from view %d"%view)
		check(p.muzzle_position().is_equal_approx(p.camera.global_position),"shot follows sights")
		cmd.aim_held=false
		for i in 55: p.tick(.016,cmd)
		check(not p.sights.visible and p.model.visible and abs(p.view_distance-p.DISTANCES[view])<.01 and p.camera.fov==66,"restore view %d"%view)
	cmd.aim_held=true
	for id in Catalog.GUNS:
		game.profile.bag[id]=1
		game.profile.bag[Catalog.GUNS[id].ammo]=35
		p.sync()
		p.select(id)
		for i in 16: p.tick(.016,cmd)
		check(p.sights.current==id and p.sights.mesh!=null and p.camera.fov==(25 if id=="Precision" else 43),"sights for "+id)
	game.profile.bag.Sight=1
	p.select("Rifle")
	cmd.move=Vector2.RIGHT
	cmd.look=Vector2(2,0)
	var start_position=p.position
	var yaw=p.yaw
	for i in 24: p.tick(.016,cmd)
	check(p.sights.optic and p.sights.visible and p.position.distance_to(start_position)>.2 and p.yaw!=yaw,"move, look and use optic")
	cmd.move=Vector2.ZERO
	cmd.look=Vector2.ZERO
	cmd.fire_held=true
	p.tick(.016,cmd)
	check(r.bullets.size()==1 and r.bullets[0].start.is_equal_approx(p.camera.global_position) and r.bullets[0].v.normalized().dot(-p.camera.global_basis.z)>.999,"projectile alignment")
	cmd.fire_held=false
	p.reload()
	for i in 18: p.tick(.016,cmd)
	check(not p.sights.visible and p.model.visible,"reload lowers sights")
	for i in 110: p.tick(.016,cmd)
	check(p.sights.visible,"held aim resumes after reload")
	p.hatchet=true
	for i in 20: p.tick(.016,cmd)
	check(not p.sights.visible and p.model.visible,"hatchet stays third person")
	p.select("Sling")
	for i in 20: p.tick(.016,cmd)
	r.end("Killed in action")
	check(not p.sights.visible and p.model.visible and p.camera.fov==66,"raid end clears sights")
	print(passed," passed / ",errors," failed")
	quit(errors)
