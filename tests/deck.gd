extends SceneTree
var errors=0
var passed=0

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(condition,line):
	if condition:
		passed+=1
	else:
		printerr("FAIL ",line)
		errors+=1

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.menus.change("Treehouse")
	var w=game.walk
	for btn in game.menus.frame.get_children():
		if btn is Button and btn.text=="Walk deck":
			btn.pressed.emit()
			break
	await physics_frame
	check(w.visible and not game.menus.visible,"enter deck")
	var original=w.feet
	var pad=game.controls
	w.handle(pad.web_event(["down",3,.12,.79],w.size))
	w.handle(pad.web_event(["move",3,.12,.54],w.size))
	for i in 15: await physics_frame
	w.handle(pad.web_event(["up",3,.12,.54],w.size))
	check(w.feet.y<original.y-.6 and pad.stick==Vector2.ZERO,"walk using touch")
	for dim in [Vector2i(960,540),Vector2i(1024,768),Vector2i(1280,576)]:
		root.size=dim
		await process_frame
		w.arrange()
		for r in w.rectangles:
			check(Rect2(Vector2.ZERO,w.size).encloses(r),"station label in bounds")
	# Visiting Missions initializes the daily and weekly windows on a fresh save.
	game.profile.update_jobs()
	var before=game.profile.data.duplicate(true)
	for i in [0,1,2,3,5,4]:
		var pt=w.rectangles[i].get_center()
		w.handle(pad.web_event(["down",5,pt.x/w.size.x,pt.y/w.size.y],w.size))
		for step in 180:
			if not w.visible or w.mode!="walk": break
			await physics_frame
		if i==4:
			check(w.mode=="ready","practice station")
			break
		check(game.menus.state==w.Deck.PAGES[i],"station "+str(i))
		var pos=w.feet
		if i==3: game.home_scene()
		game.back()
		await physics_frame
		check(w.visible and w.feet==pos and game.portrait.position.x==pos.x,"return to station")
	w.point(w.use_box.get_center())
	w.point(Vector2.ZERO)
	w.point(w.board)
	check(w.hits==1 and w.shots==2,"practice hits and misses")
	for step in 1802: await physics_frame
	check(w.mode=="score" and w.best==1,"round ends after 30 s")
	check(game.profile.data==before and not game.profile.active,"no gear or currency changes")
	w.point(w.use_box.get_center())
	check(w.shots==0 and w.mode=="round","replay practice")
	w.back()
	w.back()
	check(game.menus.state=="Treehouse" and game.lens.projection==Camera3D.PROJECTION_PERSPECTIVE,"restore lobby camera")
	print(passed," passed / ",errors," failed")
	quit(errors)
