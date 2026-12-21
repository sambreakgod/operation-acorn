extends SceneTree

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func tap(game,key):
	var event=InputEventScreenTouch.new()
	event.pressed=true
	event.position=game.controls.buttons[key]
	game.raid_input(event)

func press(ui,title):
	for child in ui.frame.get_children():
		if child is Button and child.text==title:
			child.pressed.emit()
			return
	assert(false,"Missing button "+title)

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.controls.mobile=true
	game.deploy()
	await physics_frame
	var p=game.raid.player
	var ui=game.menus
	var bag=p.profile.bag
	bag.merge({"Helmet":1,"Vest":1,"Bark plate":1,"Decoy":1},true)
	p.sync()
	p.armor_spent=8
	p.refresh_armor()
	game.hud.layout.simple=true
	game.hud.prepare_touch()
	tap(game,"bag")
	assert(ui.state=="Gear" and p.armor==57)
	press(ui,"Take off")
	assert(p.armor==37 and bag.Helmet==1 and not p.model.equipment.Helmet.visible)
	p.sync()
	assert(not p.model.equipment.Helmet.visible)
	press(ui,"Equip")
	assert(p.armor==57 and p.model.equipment.Helmet.visible)
	press(ui,"Full pack   ›")
	assert(ui.state=="Pack")
	press(ui,"Quick gear")
	var count=p.quick_count("grenade")
	press(ui,"Equip")
	assert(ui.state=="" and p.quick_item=="grenade" and p.quick_count("grenade")==count)
	game.hud.prepare_touch()
	assert(game.controls.buttons.has("grenade") and not game.controls.expanded)
	tap(game,"grenade")
	await physics_frame
	await physics_frame
	assert(p.quick_count("grenade")==count-1)
	ui.change("Gear")
	press(ui,"Fit plate")
	assert(ui.state=="" and p.activity=="plating")
	for i in 76: await physics_frame
	assert(p.bark==25 and not bag.has("Bark plate"))
	ui.change("Gear")
	ui.gear_action("gadget")
	game.controls.taps.quick_item=true
	await physics_frame
	await physics_frame
	assert(not bag.has("Decoy"))
	print("PASS gear access, armour damage, inventory, pinning, throw, plate and quick use")
	quit()
