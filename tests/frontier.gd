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
	game.profile.path="user://frontier-test.json"
	game.menus.profile=game.profile
	game.deploy()
	game.set_physics_process(false)
	var r=game.raid
	var p=r.player
	for u in r.enemies: u.queue_free()
	r.enemies.clear()
	r.rivals.clear()
	var base=Vector3(0,80,0)
	r.forest.solid(base-Vector3.UP*.1,Vector3(36,.2,40))
	r.forest.solid(base+Vector3(0,7,-14),Vector3(16,16,1))
	await physics_frame
	p.position=base
	p.yaw=0
	p.pitch=.47
	var c=game.controls.sample(.016)
	c.aim_held=true
	game.profile.bag.Sight=1
	for i in 23: p.tick(.016,c)
	check(r.hook.ready and not p.on_target,"hook lock")
	check(p.camera.fov==35,"range optic zoom")
	var obstruction=r.forest.solid(base+Vector3(0,3.5,-4),Vector3(4,4,.36),false)
	await physics_frame
	r.hook.search(p)
	check(not r.hook.ready,"blocked anchor")
	obstruction.queue_free()
	await physics_frame
	p.stamina=10
	r.hook.search(p)
	check(not r.hook.ready,"exhausted")
	p.stamina=100
	p.tick(.016,c)
	c.jump=true
	p.tick(.016,c)
	check(r.hook.active and r.hook.rope.visible and p.stamina==82,"launch")
	c.erase("jump")
	c.aim_held=false
	c.move=Vector2.RIGHT
	for i in 25: p.tick(.016,c)
	check(p.position.x>.8 and p.position.y>81.5 and p.position.z< -3,"steer and rise")
	c.jump=true
	p.tick(.016,c)
	check(not r.hook.active and not r.hook.rope.visible and p.velocity.y>5,"release")
	c.erase("jump")
	c.move=Vector2.ZERO
	p.position=base
	p.pitch=0
	p.velocity=Vector3.ZERO
	c.aim_held=true
	for i in 46: p.tick(.016,c)
	check(not r.hook.ready and absf(p.sight_range-13.5)<.3,"eye height range")
	c.aim_held=false
	c.crouch_held=true
	r.stealth.patches.append(base)
	var ant=r.spawn("Ant",base+Vector3.FORWARD*2)
	ant.rotation.y=PI
	await physics_frame
	for i in 10: p.tick(.016,c)
	ant.choose_target()
	check(r.stealth.hidden and not ant.seen,"hidden from facing ant")
	p.shoot(false)
	ant.choose_target()
	check(ant.seen and not r.stealth.hidden,"firing reveals")
	ant.memory=0
	ant.seen=false
	ant.rotation.y=0
	r.stealth.patches.pop_back()
	r.stealth.exposed=0
	for i in 33: p.tick(.016,c)
	ant.choose_target()
	check(not ant.seen and p.finisher,"rear approach")
	ant.memory=2
	check(not r.stealth.can_finish(p,ant),"alert denies takedown")
	ant.memory=0
	c.strike=true
	p.tick(.016,c)
	c.erase("strike")
	for i in 18: p.tick(.016,c)
	check(ant.dead and r.elimination.begins_with("SILENT"),"silent strike")
	r.sky.offset=0
	r.clock.elapsed=113
	r.sky.tick(r)
	check(r.sky.hearing()<.7 and r.sky.visibility_at(base)<.9,"storm muffles shots")
	r.clock.elapsed=170
	r.sky.tick(r)
	check(r.sky.visibility_at(base)<.7 and r.sky.visibility_at(Vector3.DOWN*20)==1,"mist above ground only")
	r.clock.elapsed=389
	r.sky.tick(r)
	check(r.sky.strength<.6 and r.sky.storm.peak==0,"lighter second front")
	for i in 16: p.tick(.016,c)
	game.profile.bag.Rifle=1
	game.profile.bag.Seeds=36
	p.sync()
	p.select("Rifle")
	p.bloom=0
	p.shoot(false)
	check(p.weapon=="Rifle" and p.lateral_kick==0,"centred opening shot")
	p.shoot(false)
	check(p.lateral_kick>0 and p.sequence==2,"follow-up drift")
	p.bloom=0
	p.shoot(false)
	check(p.sequence==1 and p.lateral_kick==0,"burst reset")
	p.reload()
	for i in 40: p.tick(.016,c)
	check(p.model.progress>.2 and p.model.progress<.8,"reload pose follows duration")
	print(passed," passed / ",errors," failed")
	quit(errors)
