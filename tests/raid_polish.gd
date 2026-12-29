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
	game.profile.path="user://polish-test.json"
	game.profile.data.easy=false
	game.controls.mobile=true
	game.deploy()
	game.set_physics_process(false)
	var r=game.raid
	for enemy in r.enemies: enemy.queue_free()
	r.enemies.clear()
	r.rivals.clear()
	var p=r.player
	var bag=game.profile.bag
	var base=Vector3(0,23,65)
	r.forest.solid(base-Vector3.UP*.1,Vector3(28,.2,40))
	p.position=base
	p.yaw=0 # Align with the test lane regardless of the random rescue spawn.
	var pad=game.controls
	var dt=1.0/60
	await physics_frame
	for i in 14: r.tick(dt,pad.sample(dt))
	r.forest.cache(base+Vector3.LEFT,{"Seeds":30,"Rifle":1,"Helmet":1},"Field salvage",true)
	var crate=r.forest.caches.back()
	check(crate.featured=="Rifle" and crate.preview.mesh!=null,"visible weapon")
	bag.Battery=27
	r.tick(dt,pad.sample(dt))
	check(bag.get("Seeds")==30 and crate.items=={"Rifle":1,"Helmet":1},"auto collect ammo only")
	pad.taps.use=true
	r.tick(dt,pad.sample(dt))
	check(not bag.has("Rifle") and not bag.has("Helmet"),"no overweight equip")
	bag.erase("Battery")
	pad.taps.use=true
	r.tick(dt,pad.sample(dt))
	check(p.armor==20 and p.weapon=="Sling" and p.swap_weapon=="Rifle","loot offers quick swap")
	game.hud.prepare_touch()
	var event=InputEventScreenTouch.new()
	event.pressed=true
	event.position=pad.swap_panel.get_center()
	pad.handle(event,game.hud.size.x)
	r.tick(dt,pad.sample(dt))
	check(p.weapon=="Rifle" and p.swap_weapon=="Sling","tap weapon panel to swap")
	event.pressed=false
	pad.handle(event,game.hud.size.x)
	for i in 18: r.tick(dt,pad.sample(dt))
	pad.taps.fire=true
	r.tick(dt,pad.sample(dt))
	check(p.muzzle_time>0 and p.model.flare.visible and p.recoil_speed>0 and bag.Seeds==29,"fire and recoil")
	for i in 12: r.tick(dt,pad.sample(dt))
	check(p.muzzle_time==0 and not p.model.flare.visible,"flash clears")
	pad.taps.swap=true
	r.tick(dt,pad.sample(dt))
	check(p.weapon=="Sling","swap back")
	r.forest.cache(base+Vector3.LEFT,{"Seeds":3},"Dropped kit",true)
	r.tick(dt,pad.sample(dt))
	check(bag.Seeds==29,"never vacuum discarded ammo")
	var cmd=pad.sample(dt)
	cmd.sprint_held=true
	cmd.move=Vector2.UP
	for i in 22: p.tick(dt,cmd)
	cmd.crouch_held=true
	for i in 8: p.tick(dt,cmd)
	check(p.slide_time>0,"sprint to slide")
	cmd.crouch_held=false
	cmd.jump=true
	p.tick(dt,cmd)
	check(p.slide_time==0 and p.velocity.y>7 and p.velocity.z< -8,"slide jump carries momentum")
	p.position=base+Vector3.FORWARD*10
	var unit=r.spawn("Rival",base)
	var ai=unit.tactics
	unit.target=p
	unit.goal=p.position
	unit.seen=true
	ai.magazine=0
	r.forest.solid(base+Vector3(2.2,1.25,-3),Vector3(2,2.5,.6))
	await physics_frame
	ai.defend(unit)
	check(ai.reload_left>0 and unit.shelter>0 and unit.cover.x>2,"cover while reloading")
	unit.hp=32
	ai.tick(unit,1.6)
	check(unit.hp==32 and unit.gear.has("Bandage"),"cannot heal in view")
	unit.seen=false
	ai.tick(unit,1.5)
	check(unit.hp>32 and not unit.gear.has("Bandage"),"use one bandage in cover")
	unit.seen=true
	unit.gear.erase(Catalog.GUNS[unit.weapon].ammo)
	ai.defend(unit)
	check(unit.retreat>0,"empty rival retreats")
	p.busy=0
	p.activity=""
	p.hatchet=false
	bag.Rifle=1
	bag.Pistol=1
	bag.Seeds=12
	bag.Pebbles=5
	p.sync()
	p.select("Rifle")
	p.swap_weapon="Pistol"
	p.loaded.Rifle=0
	check(p.swap_target()=="Pistol","empty magazine with reserves preserves swap")
	bag.erase("Seeds")
	p.loaded.Sling=3
	check(p.swap_target()=="Sling","ignore stale magazines sharing exhausted ammo")
	p.wear.Sling=0
	check(p.swap_target()=="Hatchet","jammed backup skipped")
	game.hud.prepare_touch()
	event.pressed=true
	event.position=pad.swap_panel.get_center()
	pad.handle(event,game.hud.size.x)
	p.tick(dt,pad.sample(dt))
	check(p.hatchet and p.swap_target()=="","tap swap to draw axe when out of ammo")
	event.pressed=false
	pad.handle(event,game.hud.size.x)
	bag.Seeds=4
	p.loaded.Pistol=2
	check(p.swap_target()=="Pistol","ammo pickup restores loaded backup")
	pad.taps.swap=true
	p.tick(dt,pad.sample(dt))
	check(not p.hatchet and p.weapon=="Pistol" and bag.Seeds==4,"swap back without firing")
	p.wear.Pistol=0
	check(p.swap_target()=="Rifle","reloadable weapon beats axe")
	print(passed," passed / ",errors," failed")
	quit(errors)
