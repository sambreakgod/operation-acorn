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

func click(ui,prefix):
	for node in ui.frame.get_children():
		if node is Button and node.text.begins_with(prefix):
			node.pressed.emit()
			return true
	return false

func start():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	var ui=game.menus
	var save=Profile.new()
	save.path="user://arsenal-test.json"
	game.profile=save
	ui.profile=save
	ui.change("Treehouse")
	check(click(ui,"Gear room") and ui.state=="Storage","lobby shortcut")
	check(click(ui,"Weapons") and ui.scrolls.home.get_child(0).get_child_count()==1,"weapon filter")
	var row=ui.scrolls.home.get_child(0).get_child(0)
	check(ui.room.accepts(Vector2.ZERO,{"from":row.origin,"id":row.item},save.data.stash),"empty raid column accepts drag")
	row.pressed.emit()
	check(save.data.kit=={"Pistol":1},"pack by tap")
	click(ui,"Add ammo")
	check(save.data.kit.Seeds==20 and save.data.stash.Seeds==10,"two magazines")
	click(ui,"Add ammo")
	check(save.data.kit.Seeds==20 and save.data.stash.Seeds==10,"no repeated transfer")
	var restored=Profile.new()
	restored.path=save.path
	check(restored.restore() and restored.data.kit==save.data.kit and restored.data.stash==save.data.stash,"both lists persist")
	ui.scrolls.away.get_child(0).get_child(1).pressed.emit()
	check(save.data.stash.Seeds==30 and not save.data.kit.has("Seeds"),"return whole stack")
	click(ui,"Store all")
	check(save.data.kit.is_empty() and save.data.stash=={"Pistol":1,"Seeds":30,"Medkit":1},"store all conserves items")
	save.data.kit={"Pistol":1,"Rifle":1}
	save.data.stash={"Seeds":100}
	save.organize("ammo")
	check(save.data.kit.Seeds==56 and save.data.stash.Seeds==44,"matching ammo for two guns")
	save.data.kit={"Pack":1,"Battery":29}
	save.organize("store","Pack")
	check(save.data.kit.has("Pack") and not save.data.stash.has("Pack"),"cannot remove load-bearing pack")
	save.organize("clear")
	check(save.data.kit.is_empty() and save.data.stash.Battery==29 and save.data.stash.Pack==1,"atomic bulk return")
	save.path="user://no-such-arsenal-folder/save.json"
	save.organize("pack","Battery")
	check(save.data.kit.is_empty() and save.data.stash.Battery==29,"save failure rolls back both columns")
	save.path=restored.path
	check(save.buy("Bark plate") and save.buy("Acorn grenade") and save.data.coins==78,"buy extra supplies")
	save.organize("pack","Acorn grenade")
	save.data.kit.merge({"Helmet":1,"Vest":1,"Bark plate":4})
	save.data.easy=false
	var pad=game.controls
	pad.mobile=true
	game.deploy()
	game.set_physics_process(false)
	await physics_frame
	var r=game.raid
	var p=r.player
	save.organize("pack","Battery")
	check(save.data.kit.is_empty() and save.data.stash.Battery==29,"cannot access gear room in raid")
	game.hud.prepare_touch()
	var finger=InputEventScreenTouch.new()
	finger.position=pad.plate_panel.get_center()
	finger.pressed=true
	pad.handle(finger,game.hud.size.x)
	p.tick(.016,pad.sample(.016))
	finger.pressed=false
	pad.handle(finger,game.hud.size.x)
	check(p.busy>0 and p.activity=="plating" and save.bag["Bark plate"]==4,"touch starts timed fit")
	for step in 76: p.tick(.016,pad.sample(.016))
	check(p.bark==25 and save.bag["Bark plate"]==3 and p.model.bark_rows[0].visible,"plate fitted once")
	for i in 2:
		p.fit_plate()
		for step in 76: p.tick(.016,pad.sample(.016))
	check(p.armor==140 and not p.fit_plate() and save.bag["Bark plate"]==1,"three plate cap plus vest and helmet")
	p.hurt(50,p.position)
	p.sync()
	check(p.armor==110 and p.bark==45 and p.armor_spent==0 and not p.model.bark_rows[2].visible,"bark absorbs first and stays damaged")
	check(r.gear.stock(p)==3,"two free acorns plus packed one")
	for i in 2: r.gear.throw_nut(p)
	check(save.bag["Acorn grenade"]==1 and r.gear.stock(p)==1,"use free ones first")
	for i in 2: r.gear.throw_nut(p)
	check(r.gear.stock(p)==0 and r.gear.active.size()==3 and not save.bag.has("Acorn grenade"),"no extra throws")
	for i in 105: r.gear.tick(r,.016)
	check(r.gear.active.is_empty(),"grenades detonate")
	check(save.finish("Extracted",33) and save.data.stash["Bark plate"]==2 and not save.data.stash.has("Acorn grenade"),"only unused supplies return")
	ui.change("Results")
	check(click(ui,"Gear room") and ui.state=="Storage" and game.raid==null,"directly unpack from results")
	print(passed," passed / ",errors," failed")
	quit(errors)
