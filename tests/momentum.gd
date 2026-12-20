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
	game.profile.path="user://momentum-test.json"
	game.deploy()
	var r=game.raid
	for enemy in r.enemies: enemy.queue_free()
	r.enemies.clear()
	r.rivals.clear()
	var p=r.player
	var w=r.forest
	# Keep artificial fixtures clear of the procedural canopy below.
	var base=Vector3(0,64,79)
	w.solid(base-Vector3.UP*.1,Vector3(12,.2,15))
	w.solid(base+Vector3(.99,2,0),Vector3(1,5,14))
	p.position=base+Vector3(0,.3,5)
	for j in 18: await physics_frame
	Input.action_press("forward")
	Input.action_press("sprint")
	game.controls.taps.jump=true
	for j in 24: await physics_frame
	check(p.parkour.side==1 and p.velocity.z< -8,"running along the wall")
	game.controls.taps.jump=true
	for j in 5: await physics_frame
	check(p.velocity.x< -4 and p.velocity.y>4,"kick off wall run")
	Input.action_release("sprint")
	Input.action_release("forward")
	p.position=base+Vector3(-2,5,3)
	p.velocity=Vector3.ZERO
	for j in 30: await physics_frame
	Input.action_press("forward")
	for j in 12: await physics_frame
	check(p.parkour.roll>0 and p.velocity.z< -5,"rolling after a long drop")
	Input.action_release("forward")
	base=Vector3(0,67,64)
	var hill=w.solid(base,Vector3(5,.2,9))
	hill.rotation.x=-.4
	p.position=base+Vector3.UP*.5
	p.velocity=Vector3.ZERO
	for j in 30: await physics_frame
	Input.action_press("forward")
	Input.action_press("crouch")
	for j in 10: await physics_frame
	check(p.parkour.slide and p.get_real_velocity().y< -2,"sliding with gravity")
	Input.action_release("crouch")
	Input.action_release("forward")
	base=Vector3(0,67,50)
	w.solid(base-Vector3.UP*.1,Vector3(3,.2,2))
	var limb=w.solid(base+Vector3(.77,-.2,-7),Vector3(1.12,.4,5))
	limb.add_to_group("limb")
	p.position=base+Vector3.UP*.25
	p.velocity=Vector3.ZERO
	for j in 24: await physics_frame
	Input.action_press("forward")
	game.controls.taps.jump=true
	for j in 4: await physics_frame
	check(p.parkour.landing!=null,"acquire off-centre branch")
	for j in 43: await physics_frame
	check(p.is_on_floor() and abs(p.position.x-.77)<.35 and p.position.y>base.y-.1,"land on branch")
	Input.action_press("sprint")
	for j in 7: await physics_frame
	check(p.parkour.on_branch and p.velocity.z< -9,"sprinting along branch")
	Input.action_release("sprint")
	Input.action_release("forward")
	p.position=Oakwood.at(Vector2(4.65,65.9))+Vector3.UP*.18
	p.yaw=-PI/2
	p.velocity=Vector3.ZERO
	p.stamina=100
	for j in 18: await physics_frame
	Input.action_press("forward")
	Input.action_press("jump")
	for j in 110:
		await physics_frame
		if p.brace>0: break
	check(p.brace>0,"climb Goldleaf")
	Input.action_release("jump")
	p.yaw=0
	for j in 19: await physics_frame
	game.controls.taps.jump=true
	for j in 4: await physics_frame
	check(p.parkour.landing!=null,"assist on actual bough")
	for j in 43: await physics_frame
	check(p.is_on_floor() and p.position.z<58.4 and p.position.y>4,"cross Goldleaf gap in Oakwood")
	print(passed," passed / ",errors," failed")
	quit(errors)
