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
	game.profile.path="user://wardrobe-test.json"
	var profile=game.profile
	var ui=game.menus
	ui.profile=profile
	var old=profile.data.duplicate(true)
	old.erase("style")
	check(profile.validated(old) and old.style.Coat=="Natural","old save migration")
	old.style.Pattern="Invalid"
	check(not profile.validated(old),"reject unknown pattern")
	ui.change("Treehouse")
	for node in ui.frame.get_children():
		if node is Button and node.text=="Wardrobe": node.pressed.emit()
	check(ui.state=="Wardrobe","wardrobe button")
	var original_fur=game.portrait.fur
	ui.try_style("Outfit","Night watch")
	ui.save_style()
	check(ui.state=="Wardrobe" and profile.data.style.Outfit=="Pathfinder","locked outfit")
	ui.try_style("Coat","Honey")
	ui.try_style("Pattern","Bandit")
	check(game.portrait.fur==Color("ffae39") and game.portrait.pattern=="Bandit","live preview")
	game.back()
	check(game.portrait.fur==original_fur and game.portrait.pattern=="Plain","cancel restores")
	profile.data.stats.kills=8
	profile.data.kit={"Helmet":1,"Vest":1,"Pack":1,"Pistol":1,"Rifle":1}
	ui.change("Wardrobe")
	ui.try_style("Outfit","Night watch")
	ui.try_style("Pattern","Blaze")
	ui.try_style("Coat","Snow")
	ui.save_style()
	var copy=Profile.new()
	copy.path=profile.path
	check(copy.restore() and copy.data.style==ui.draft,"save and reload")
	check(ui.state=="Treehouse" and game.portrait.equipment.Helmet.visible,"preview helmet")
	game.deploy()
	var p=game.raid.player
	check(p.model.pattern=="Blaze" and p.model.fur==Color("f7ead7"),"raid appearance")
	check(p.model.equipment.Pack.visible and p.model.equipment.Vest.visible and p.armor==65,"equipped gear")
	check(p.model.spare_id=="Rifle" and p.model.current=="Pistol","two weapons")
	p.select("Rifle")
	check(p.model.spare_id=="Pistol" and p.model.current=="Rifle","swap")
	profile.move_item(profile.bag,profile.secure,"Helmet")
	p.sync()
	check(not p.model.equipment.Helmet.visible and p.armor==45,"secure helmet removes protection")
	game.raid.end("Killed in action")
	check(copy.restore() and copy.data.style.Outfit=="Night watch" and not copy.data.stash.has("Vest"),"appearance survives kit loss")
	print(passed," passed / ",errors," failed")
	quit(errors)
