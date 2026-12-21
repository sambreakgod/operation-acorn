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
	var profile=Profile.new()
	game.profile=profile
	game.menus.profile=profile
	profile.path="user://deep-test.json"
	game.controls.mobile=true
	game.deploy()
	game.set_physics_process(false)
	var r=game.raid
	var p=r.player
	for foe in r.enemies: foe.queue_free()
	r.enemies.clear()
	r.rivals.clear()
	await physics_frame
	for i in 3:
		var id=r.treasures.NAMES[i]
		p.position=r.treasures.sites[i]+Vector3.BACK*6
		r.levels.update(r,.016)
		var foe=r.treasures.guards[i]
		r.levels.update(r,.016)
		check(r.treasures.guards[i]==foe,"one guardian "+id)
		r.damage(foe,10,p.position,true)
		check(foe.hp==foe.max_hp-10 and r.chip==foe.max_hp,"health trail "+id)
		r.damage(foe,400,p.position,true,true)
		r.damage(foe,400,p.position,true,true)
		check(r.streak==i+1 and r.elimination.contains("HEADSHOT"),"kill feedback "+id)
		var loot=r.forest.caches.back()
		check(loot.has("treasure") and loot.items.has(id) and loot.featured==id,"unique model "+id)
		profile.bag.Battery=60
		r.take_all(loot,profile.bag)
		check(loot.items.has(id) and r.treasures.count(profile)==i,"full pack "+id)
		profile.bag.erase("Battery")
		r.take_all(loot,profile.bag)
		if i==0: check(profile.move_item(profile.bag,profile.secure,id),"secure treasure")
		check(r.treasures.count(profile)==i+1,"hunt credit "+id)
	var base=Vector3(0,80,0)
	r.forest.solid(base-Vector3.UP*.1,Vector3(20,.2,24))
	var rail=r.forest.solid(base+Vector3(0,.37,-1.15),Vector3(4,.74,.22),false)
	r.forest.solid(base+Vector3(6,3,-1.7),Vector3(4,6,.3))
	p.position=base
	p.yaw=0
	p.velocity=Vector3.ZERO
	await physics_frame
	for step in 10: p.tick(.016,game.controls.sample(.016))
	check(not p.low_barrier(Vector3.FORWARD,true),"protected rail")
	rail.add_to_group("climb")
	var c=game.controls.sample(.016)
	c.simple_touch=true
	c.move=Vector2.UP
	c.sprint_held=false
	p.tick(.016,c)
	check(p.vault>0,"walking vault")
	p.vault=0
	p.lock=0
	p.cooldown=0
	p.position=base+Vector3.RIGHT*6
	p.velocity=Vector3.ZERO
	for step in 15: p.tick(.016,game.controls.sample(.016))
	c.jump_held=false
	c.jump=true
	for step in 20:
		p.tick(.016,c)
		c.erase("jump")
	check(p.climbing,"tap to grab")
	p.position=base+Vector3.LEFT*6
	p.climbing=false
	p.aiming=true
	p.zoom=1
	p.pitch=0
	p.view(.016)
	profile.data.auto_fire=false
	var eye=p.camera.global_position
	var bug=r.spawn("Stag",eye-p.camera.global_basis.z*8)
	bug.position.y-=bug.mid
	await physics_frame
	p.update_trigger(.016)
	check(p.under_sight==bug and not p.on_target,"aim feedback with auto-fire off")
	r.forest.solid(eye-p.camera.global_basis.z*4,Vector3(3,4,.3))
	await physics_frame
	p.update_trigger(.016)
	check(p.under_sight==null,"no aim through cover")
	var coins=profile.data.coins
	var loose=profile.bag.Acorns
	check(profile.finish("Extracted",30) and profile.data.coins==coins+loose+180,"hunt bonus")
	check(not profile.finish("Extracted",30),"no double award")
	for id in r.treasures.NAMES:
		check(profile.data.stash.has(id),"bank "+id)
		profile.organize("pack",id)
	coins=profile.data.coins
	check(profile.deploy() and r.treasures.count(profile)==0,"repeat hunt starts empty")
	check(profile.finish("Extracted",31) and profile.data.coins==coins,"no award from stash")
	print(passed," passed / ",errors," failed")
	quit(errors)
