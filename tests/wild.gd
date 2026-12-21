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
	game.profile.path="user://wild-test.json"
	game.controls.mobile=true
	game.deploy()
	game.set_physics_process(false)
	var r=game.raid
	for enemy in r.enemies: enemy.queue_free()
	r.enemies.clear()
	r.rivals.clear()
	var p=r.player
	check(r.vines.loops.size()==7,"swing routes built")
	check(not p.profile.buy("Thorn"),"not sold by vendors")
	var base=Vector3(0,54,44)
	r.location="Sky Landing"
	p.position=base+Vector3.BACK
	p.yaw=0
	p.velocity=Vector3.ZERO
	await physics_frame
	var c=game.controls.sample(.016)
	c.simple_touch=true
	for i in 10: p.tick(.016,c)
	c.move=Vector2.UP
	p.tick(.016,c)
	check(r.vines.nearby!=null,"golden loop in reach")
	c.jump=true
	p.tick(.016,c)
	c.erase("jump")
	check(r.vines.active!=null,"tap to swing")
	check(not r.vines.active.rope.material_override is ShaderMaterial,"vine stays visible")
	for i in 15: p.tick(.016,c)
	check(p.position.y>54.5 and p.position.z<43,"arc above bridge")
	for i in 16: p.tick(.016,c)
	check(r.vines.active==null and p.velocity.z< -9,"automatic launch")
	for i in 65: p.tick(.016,c)
	check(p.is_on_floor() and p.position.y>=54 and p.position.z<34,"land on bridge")
	base=Vector3(0,80,0)
	p.position=base
	p.velocity=Vector3.ZERO
	r.forest.solid(base-Vector3.UP*.1,Vector3(30,.2,34))
	var wall=r.barricades.place(r.forest,base+Vector3.FORWARD*1.6,true)
	var count=r.forest.caches.size()
	await physics_frame
	check(r.axe_target()==wall,"axe in reach")
	r.melee()
	check(r.barricades.pieces[wall].braces.size()==1,"break a brace")
	r.melee()
	check(not r.barricades.pieces.has(wall) and r.forest.caches.size()==count,"open path")
	var crate=r.barricades.place(r.forest,base+Vector3.FORWARD*3,false)
	await physics_frame
	var muzzle=base+Vector3.UP*.65
	for j in 2:
		r.volley(p,muzzle,muzzle+Vector3.FORWARD*4,Catalog.GUNS.Sling,0)
		for i in 5: r.projectiles(.016)
	check(not r.barricades.pieces.has(crate),"destroy crate with sling")
	r.barricades.hit(r,crate,300)
	check(r.forest.caches.size()==count+1 and r.forest.caches.back().items.has("Arrows"),"one loot pile")
	wall=r.barricades.place(r.forest,base+Vector3.FORWARD*4,true)
	await physics_frame
	r.gear.detonate(r,base+Vector3(0,.7,-3))
	check(not r.barricades.pieces.has(wall),"grenade breaks wall")
	var ant=r.spawn("Ant",base+Vector3(-1,0,-7))
	var second=r.spawn("Ant",base+Vector3(1,0,-7))
	await physics_frame
	ant.choose_target()
	check(second.memory>0 and second.target==null,"call shares location")
	second.choose_target()
	ant.choose_target()
	check(second.pack.waypoint!=null or ant.pack.waypoint!=null,"split approach")
	ant.hp=8
	ant.position.z=-5
	ant.choose_target()
	check(ant.pack.retreat_left>0 and ant.pack.waypoint.z<ant.position.z,"wounded insect retreats")
	for bug in [ant,second]: bug.queue_free()
	r.enemies.clear()
	await physics_frame
	for species in ["Spider","Hornet","Stag"]:
		r.events.hunt(r,base+Vector3.FORWARD*3,species)
		var foe=r.events.champion
		var hunt=foe.crown
		await physics_frame
		foe.choose_target()
		hunt.ready_in=0
		check(hunt.tick(foe,.016) and hunt.mark.visible,"warn "+species)
		var cover=r.forest.solid(base+Vector3(0,1.5,-1.6),Vector3(5,3,.3))
		await physics_frame
		var health=p.hp
		hunt.tick(foe,1.1)
		check(p.hp==health and r.bullets.is_empty(),"cover protects from "+species)
		cover.queue_free()
		await physics_frame
		hunt.strike(foe)
		if species=="Hornet":
			check(r.bullets.size()==3,"hornet fan")
			for i in 30: r.projectiles(.016)
		else: check(p.hp<health and p.effects.has("Venom" if species=="Spider" else "Slow"),"area attack "+species)
		r.damage(foe,1000,p.position,true)
		var loot=r.forest.caches.back()
		check(loot.items.has("Thorn") and loot.items.has("Arrows"),"exclusive weapon "+species)
		if species=="Stag":
			r.take_all(loot,p.profile.bag)
			p.sync()
			p.select("Thorn")
			check(p.weapon=="Thorn" and p.loaded.Thorn==4,"equip Thorncaster")
		r.enemies.clear()
	var test=r.spawn("Stag",base+Vector3.FORWARD*6)
	await physics_frame
	muzzle=base+Vector3.UP*test.mid
	r.volley(p,muzzle,test.center(),Catalog.GUNS.Thorn,0)
	for i in 7: r.projectiles(.016)
	check(test.hp<test.max_hp and test.snared>0,"thorn roots target")
	print(passed," passed / ",errors," failed")
	quit(errors)
