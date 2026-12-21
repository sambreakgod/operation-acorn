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
	game.profile.path="user://survival-test.json"
	game.menus.profile=game.profile
	game.deploy()
	game.set_physics_process(false)
	var r=game.raid
	var p=r.player
	var ui=game.menus
	var b=game.profile.bag
	var start=Vector3(0,80,10)
	p.position=start
	p.velocity=Vector3.ZERO
	p.yaw=0
	for foe in r.enemies: foe.queue_free()
	r.enemies.clear()
	r.rivals.clear()
	r.forest.solid(start-Vector3.UP*.1,Vector3(18,.2,32))
	r.forest.cache(start+Vector3.LEFT,{"Battery":3,"Royal":1,"Medkit":1},"Field salvage",true)
	var crate=r.forest.caches.back()
	await physics_frame
	check(crate.tier==4 and crate.has("shaft"),"gold beam")
	check(ui.Salvage.ordered(crate.items)[0]=="Royal","rarest first")
	r.contextual()
	check(r.auto_pickup(),"close range pickup")
	p.position=start+Vector3.RIGHT*1.4
	r.contextual()
	check(r.near and not r.auto_pickup(),"stop to inspect")
	p.position=start
	r.contextual()
	check(r.prompt.contains("Nutcracker"),"pickup preview")
	ui.change("Pack")
	ui.Salvage.inspect_loot(ui)
	check(ui.state=="Salvage" and crate.manual,"open satchel")
	ui.Salvage.collect(ui,crate,"Royal")
	check(b.has("Royal") and crate.items.size()==2 and p.slots.has("Royal"),"single weapon transfer")
	check(crate.tier<4,"refresh beam")
	game.back()
	game.back()
	r.tick(.016,game.controls.sample(.016))
	check(not b.has("Medkit") and crate.items.has("Medkit"),"leave rest in Easy")
	b.Battery=24
	ui.Salvage.collect(ui,crate,"Battery")
	check(b.Battery==25 and crate.items.Battery==2,"only fitting amount")
	ui.Salvage.collect(ui,crate,"Battery")
	check(crate.items.Battery==2,"no negative capacity")
	b.erase("Battery")
	ui.Salvage.collect(ui,crate,"")
	check(not r.forest.caches.has(crate) and ui.state=="Pack","collect remainder")
	game.back()
	check(game.sfx.spatial.size()==8 and game.sfx.streams.size()==game.sfx.TONES.size(),"audio bank and pool")
	var ledge=r.forest.solid(start+Vector3(0,1,-2),Vector3(4,2,2.78))
	await physics_frame
	p.position=start+Vector3.UP*1.3
	p.velocity=Vector3.DOWN*3
	p.move_and_slide()
	p.catch_window=.4
	var cmd=game.controls.sample(.016)
	cmd.move=Vector2.UP
	for i in 11: p.tick(.016,cmd)
	check(p.position.y>start.y+1.99,"hands-free ledge catch")
	ledge.queue_free()
	await physics_frame
	p.position=start
	p.velocity=Vector3.ZERO
	cmd.sprint_held=true
	for i in 25: p.tick(.016,cmd)
	cmd.jump=true
	p.tick(.016,cmd)
	check(p.velocity.y>9 and p.velocity.z< -9,"sprint launch")
	print(passed," passed / ",errors," failed")
	quit(errors)
