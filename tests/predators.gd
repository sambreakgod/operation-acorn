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
	game.profile.path="user://predators-test.json"
	game.menus.profile=game.profile
	game.deploy()
	game.set_physics_process(false)
	var r=game.raid
	var p=r.player
	check(r.enemies.size()==17 and r.enemies.any(func(u):return u.kind=="Fox"),"Fox in daytime roster")
	p.position=Vector3(56,-20,18)
	r.levels.update(r,.016)
	check(r.enemies.any(func(u):return u.kind=="Viper"),"Viper in Spore Lab")
	r.clock.elapsed=r.clock.night
	r.reinforcement=INF
	r.milestones(r.clock.night-.02)
	check(r.enemies.any(func(u):return u.kind=="Owl") and r.enemies.size()<=r.NIGHT_LIMIT,"Night owl within cap")
	for u in r.enemies: u.queue_free()
	r.enemies.clear()
	r.rivals.clear()
	await physics_frame
	var base=Vector3(0,80,0)
	r.forest.solid(base-Vector3.UP*.1,Vector3(22,.2,24))
	for kind in ["Fox","Viper","Owl"]:
		p.position=base
		p.hp=100
		p.effects.clear()
		var foe=r.spawn(kind,base+Vector3(0,3.0 if kind=="Owl" else .04,-4.3))
		foe.aggression=1.3
		var wall=r.forest.solid(base+Vector3(0,2,-2),Vector3(6,5,.28))
		await physics_frame
		foe.choose_target()
		check(not foe.seen,kind+" blocked by wall")
		wall.queue_free()
		await physics_frame
		foe.think=0
		foe.tick(.016)
		check(foe.windup>0 and p.hp==100,kind+" warning")
		for i in 120:
			foe.tick(.016)
			await physics_frame
		check(p.hp<100 and p.effects.has(foe.cfg[7]),kind+" attack")
		r.damage(foe,500,p.position,true)
		check(foe.dead and r.forest.caches.back().items.has("Amber"),kind+" salvage")
		foe.queue_free()
		r.enemies.clear()
	print(passed," passed / ",errors," failed")
	quit(errors)
