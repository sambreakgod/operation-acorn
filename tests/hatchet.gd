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
	game.profile.path="user://hatchet-test.json"
	game.controls.mobile=true
	game.deploy()
	game.set_physics_process(false)
	var r=game.raid
	for enemy in r.enemies: enemy.queue_free()
	r.enemies.clear()
	r.rivals.clear()
	var p=r.player
	var base=Vector3(0,11,80)
	r.forest.solid(base-Vector3.UP*.1,Vector3(20,.2,34))
	p.position=base
	p.yaw=0
	var far=r.spawn("Stag",base+Vector3.FORWARD*2.1)
	var near=r.spawn("Stag",base+Vector3.FORWARD*1.4)
	var behind=r.spawn("Stag",base+Vector3.BACK)
	var health=near.hp
	var pad=game.controls
	await physics_frame
	var cmd=pad.sample(.016)
	cmd.simple_touch=true
	p.tick(.016,cmd)
	game.hud.prepare_touch()
	check(p.axe_near and pad.buttons.has("strike"),"nearby quick action")
	check(r.axe_target()==near,"nearest in front")
	var wall=r.forest.solid(base+Vector3(0,1,-.7),Vector3(5,2,.2))
	await physics_frame
	check(r.axe_target()==null,"wall blocks axe")
	wall.queue_free()
	await physics_frame
	var ammo=p.rounds(p.weapon)
	pad.taps.strike=true
	p.tick(.016,pad.sample(.016))
	check(p.model.axe.visible and not p.model.gun.visible and near.hp==health,"wind up")
	for i in 15: p.tick(.016,cmd)
	check(near.hp==health-43 and far.hp==health and behind.hp==health,"single impact")
	for i in 27: p.tick(.016,cmd)
	check(p.model.gun.visible and not p.model.axe.visible,"quick return")
	pad.taps.cycle=true
	p.tick(.016,pad.sample(.016))
	check(p.hatchet and p.model.axe.visible,"select hatchet")
	cmd.fire_held=true
	for i in 55: p.tick(.016,cmd)
	check(near.hp==health-129 or near.dead,"repeat swing")
	check(p.rounds(p.weapon)==ammo and r.bullets.is_empty(),"no ammo cost")
	cmd.fire_held=false
	for i in 34: p.tick(.016,cmd)
	pad.taps.cycle=true
	p.tick(.016,pad.sample(.016))
	check(not p.hatchet and p.model.gun.visible,"cycle back")
	print(passed," passed / ",errors," failed")
	quit(errors)
