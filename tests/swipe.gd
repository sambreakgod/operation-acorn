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

func touch(pos,kind,id=0):
	var event
	if kind=="drag": event=InputEventScreenDrag.new()
	else:
		event=InputEventScreenTouch.new()
		event.pressed=kind=="press"
		event.canceled=kind=="cancel"
	event.index=id
	event.position=pos
	root.push_input(event,true)

func settle():
	for i in 4: await process_frame

func start():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	var ui=game.menus
	var profile=Profile.new()
	profile.path="user://swipe-test.json"
	ui.profile=profile
	game.profile=profile
	game.controls.mobile=true
	for key in Catalog.GUNS:
		if key!="Sling": profile.data.stash[key]=2
	var data=profile.data
	var before=data.stash.duplicate()
	ui.change("Storage")
	await settle()
	var a=ui.scrolls.home
	var b=ui.scrolls.away
	var p=a.get_global_rect().get_center()+Vector2.DOWN*55
	var q=b.get_global_rect().get_center()
	touch(p,"press")
	touch(p-Vector2(2,80),"drag")
	check(a.scroll_vertical==80,"list follows finger")
	touch(p,"press",1)
	touch(q,"drag",1)
	touch(q,"release",1)
	touch(q,"drag")
	touch(q,"release")
	check(before==data.stash and data.kit.is_empty(),"vertical swipe crossing columns never transfers")
	touch(p,"press")
	touch(p-Vector2(0,90),"drag")
	touch(p-Vector2(0,90),"release")
	var released=a.scroll_vertical
	ui.swipe.tick(.035)
	check(a.scroll_vertical>released,"flick coasts")
	touch(p,"press")
	touch(p,"release")
	check(before==data.stash and ui.swipe.speed==0,"tap stops flick safely")
	touch(p,"press")
	touch(q,"drag")
	touch(q,"cancel")
	check(before==data.stash,"cancel horizontal drag")
	a.scroll_vertical=189
	await settle()
	var first=a.get_child(0).get_child(4)
	p=first.get_global_rect().get_center()
	touch(p,"press")
	touch(p+Vector2(3,3),"release")
	await settle()
	check(data.kit.size()==1,"small tap jitter packs once")
	check(ui.scrolls.home.scroll_vertical==189,"list retains offset after transfer")
	p=ui.scrolls.away.get_child(0).get_child(0).get_global_rect().get_center()
	touch(p,"press")
	touch(p-Vector2(90,2),"drag")
	touch(ui.scrolls.home.get_global_rect().get_center(),"release")
	await settle()
	check(data.kit.is_empty() and data.stash==before,"horizontal drag returns stack")
	var mouse=InputEventMouseButton.new()
	mouse.position=ui.scrolls.home.get_global_rect().get_center()
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.pressed=true
	root.push_input(mouse,true)
	var move=InputEventMouseMotion.new()
	move.position=mouse.position+Vector2.DOWN*66
	root.push_input(move,true)
	mouse.position=move.position
	mouse.pressed=false
	root.push_input(mouse,true)
	check(ui.scrolls.home.scroll_vertical==123 and data.kit.is_empty(),"mouse drag scrolls without transferring")
	ui.change("Trading post")
	await settle()
	p=ui.scrolls.b.get_global_rect().get_center()
	touch(p,"press")
	touch(p-Vector2(0,92),"drag")
	touch(p-Vector2(0,92),"release")
	check(ui.scrolls.b.scroll_vertical>0 and data.coins==110 and data.stash==before,"scroll without buying")
	data.kit={"Pistol":1,"Seeds":20,"Medkit":1,"Vest":1,"Helmet":1,"Bark plate":2,"Bandage":2,"Cones":6}
	game.deploy()
	game.set_physics_process(false)
	ui.change("Pack")
	await settle()
	var inventory=profile.bag.duplicate()
	p=ui.scrolls.a.get_global_rect().end-Vector2(49,60)
	touch(p,"press")
	touch(p-Vector2(0,120),"drag")
	touch(p-Vector2(0,120),"release")
	check(ui.scrolls.a.scroll_vertical>0 and profile.bag==inventory and profile.secure.is_empty(),"swiping over drop buttons is safe")
	print(passed," passed / ",errors," failed")
	quit(errors)
