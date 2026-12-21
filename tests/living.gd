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
	var save=Profile.new()
	save.path="user://living-check.json"
	var old=save.data.duplicate(true)
	old.erase("trim")
	old.erase("lockers")
	check(save.validated(old) and old.lockers==[{}],"legacy profile gains free locker")
	old.lockers=[{"Pistol":-3}]
	check(not save.validated(old),"reject invalid kit")
	save.organize("pack","Pistol")
	save.Lockers.change(save,"swap",0)
	check(save.data.kit.is_empty() and save.data.lockers[0]=={"Pistol":1},"stash prepared kit")
	save.Lockers.change(save,"expand",1)
	save.Lockers.change(save,"expand",1)
	save.Lockers.change(save,"expand",2)
	check(save.data.coins==30 and save.data.lockers.size()==2,"no duplicated construction or overdraft")
	save.Lockers.change(save,"paint",2)
	var copy=Profile.new()
	copy.path=save.path
	check(copy.restore() and copy.data==save.data,"locker and colour persist")
	var snapshot=copy.data.duplicate(true)
	copy.path="user://no-directory/here.json"
	copy.Lockers.change(copy,"swap",0)
	check(copy.data==snapshot,"rollback on write failure")
	save.deploy()
	save.Lockers.change(save,"swap",0)
	check(not save.bag.has("Pistol") and save.data.lockers[0].has("Pistol"),"no access inside raid")
	save.finish("Killed in action",13)
	save.Lockers.change(save,"empty",0)
	check(save.data.stash.Pistol==1 and save.data.lockers[0].is_empty(),"stored weapon survives death once")
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=save
	game.menus.profile=save
	game.menus.change("Lockers")
	game.deploy()
	game.set_physics_process(false)
	var r=game.raid
	var p=r.player
	for foe in r.enemies: foe.queue_free()
	r.enemies.clear()
	r.rivals.clear()
	await physics_frame
	var events=r.events.woods
	r.events.jackpot=true
	r.events.drop_count=1
	var drop=Oakwood.at(Vector2(12,62))
	r.events.launch(r,drop)
	check(r.events.next_drop==r.clock.duration*.65,"bonus delivery scheduled")
	r.clock.elapsed=12
	r.events.fly(r,.016)
	r.events.launch(r,drop)
	r.clock.elapsed=24
	r.events.fly(r,.016)
	check(r.forest.caches.back().items.has("Royal resin") and r.events.next_drop==INF,"one golden bonus")
	r.clock.elapsed=0
	var site=Oakwood.at(Vector2(0,56))
	events.convoy(r,site)
	events.march(r)
	var bug=events.carrier
	check(r.enemies.size()==2 and bug.cargo and bug.goal!=site,"moving carrier and escort")
	check(r.events.drop_points().has(bug.position),"map follows cargo")
	var initial=bug.position
	for i in 40: bug.tick(.016)
	check(bug.position.distance_to(initial)>.5,"convoy movement")
	r.damage(bug,10,p.position,true,true)
	check(bug.hp==bug.max_hp-10 and bug.armour.hp==54,"headshots bypass shell")
	r.damage(bug,36,p.position,true)
	check(bug.hp>bug.max_hp-46 and bug.armour.plates.size()==2,"body protection and plate loss")
	r.damage(bug,56,p.position,true)
	check(bug.armour.plates.is_empty() and r.cracked,"shell shatters")
	r.damage(bug,100,p.position,true)
	check(not events.moving() and r.forest.caches.back().items.has("Amber"),"recover cargo")
	p.position=Oakwood.at(Vector2(0,65))
	events.rain(r,p.position)
	var amount=events.falling.size()
	var count=r.forest.caches.size()
	check(amount>0,"open sky windfalls")
	r.clock.elapsed=1
	events.tick(r)
	check(events.falling.front().ring.visible,"impact warning")
	var health=p.hp
	r.clock.elapsed=2
	events.tick(r)
	check(p.hp<health,"standing under falling nut")
	r.clock.elapsed=12
	events.tick(r)
	events.tick(r)
	check(r.forest.caches.size()==count+amount and events.falling.is_empty(),"windfalls resolve once")
	p.position=Vector3(0,-20,45)
	events.tunnel(r,30)
	check(events.warning==34,"breach warning")
	count=r.enemies.size()
	events.tunnel(r,35)
	events.tunnel(r,40)
	check(events.invaded and r.enemies.size()==count+2,"single tunnel wave")
	var pad=r.forest.beacons[2].position
	r.clock.call_bird(2)
	count=r.enemies.size()
	events.defend(r,pad,21)
	check(not events.defended,"wait for late defence")
	events.defend(r,pad,16)
	events.defend(r,pad,11)
	check(events.defended and r.enemies.size()==count+1,"one response per call")
	p.position=Vector3(0,80,0)
	r.forest.solid(p.position-Vector3.UP*.1,Vector3(10,.2,10))
	r.forest.solid(p.position+Vector3(0,.48,-1),Vector3(4,.96,.3))
	p.yaw=0
	p.velocity=Vector3.ZERO
	await physics_frame
	var cmd=game.controls.sample(.016)
	cmd.simple_touch=true
	for i in 12: p.tick(.016,cmd)
	check(p.cover_ready,"contextual cover")
	cmd.crouch_held=true
	cmd.aim_held=true
	for i in 10: p.tick(.016,cmd)
	check(p.pain>0 and p.focus==0,"taking damage delays steady aim")
	for i in 40: p.tick(.016,cmd)
	check(p.peeking and p.focus>.95,"steady peek")
	cmd.aim_held=false
	for i in 12: p.tick(.016,cmd)
	check(p.low and p.focus==0,"return under cover")
	print(passed," passed / ",errors," failed")
	quit(errors)
