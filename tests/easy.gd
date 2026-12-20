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
	var profile=game.profile
	game.menus.profile=profile
	profile.path="user://easy-test.json"
	var old=profile.data.duplicate(true)
	old.erase("easy")
	check(profile.validated(old) and old.easy,"older saves start on Easy")
	game.menus.change("Title")
	game.menus.toggle_easy()
	var copy=Profile.new()
	copy.path=profile.path
	check(copy.restore() and not copy.data.easy,"Standard saved")
	game.menus.toggle_easy()
	game.menus.play_from_title()
	var r=game.raid
	var p=r.player
	check(r.easy and is_instance_valid(r.supply),"default guided raid")
	for i in 20: await physics_frame
	var spawn=p.position
	p.position=Oakwood.at(Vector2(.85,64.45))
	Input.action_press("jump")
	game.controls.taps.jump=true
	for i in 4: await physics_frame
	check(is_instance_valid(r.supply) and p.velocity.y>0,"jump leaves the supply crate in place")
	Input.action_release("jump")
	p.position=spawn
	p.velocity=Vector3.ZERO
	for i in 15: await physics_frame
	Input.action_press("forward")
	for i in 56: await physics_frame
	Input.action_release("forward")
	check(p.weapon=="Scatter" and profile.bag.Cones==12 and not r.supply,"auto loot and equip")
	p.hurt(40,p.position+Vector3.RIGHT)
	check(p.hp==80,"half damage")
	for i in 30: await physics_frame
	check(p.hp==80,"recovery delay")
	p.recovery_delay=.01
	for i in 20: await physics_frame
	check(p.hp>80 and p.hp<=100,"passive recovery")
	p.position=r.forest.beacons[0].position+Vector3.BACK*2
	p.velocity=Vector3.ZERO
	for i in 4: await physics_frame
	check(r.exit_index==0 and r.clock.beacon==-1,"manual beacon")
	var count=r.enemies.size()
	game.controls.taps.use=true
	for i in 3: await physics_frame
	check(r.clock.beacon==0 and r.enemies.size()<=count,"pickup without extra enemies")
	r.clock.elapsed=r.clock.arrival-.02
	for i in 4: await physics_frame
	check(r.outcome=="Extracted" and profile.data.stash.get("Scatter")==1,"extraction saves supplies")
	for i in 200:
		if game.menus.state=="Results": break
		await physics_frame
	game.menus.replay()
	check(game.raid!=r and game.raid.easy and profile.active and profile.bag.has("Sling") and profile.data.stash.get("Scatter")==1,"free replay preserves loot")
	print(passed," passed / ",errors," failed")
	quit(errors)
