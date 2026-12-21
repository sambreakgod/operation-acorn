extends SceneTree
var passed=0
var errors=0

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func verify(condition,line):
	if condition: passed+=1
	else:
		errors+=1
		printerr("FAIL ",line)

func run():
	var p=Profile.new()
	p.path="user://test-bench.json"
	p.data.stash={"Scrap":8,"Bandage":1,"Battery":1,"Cap":1,"Royal jelly":1,"Amber":1}
	var original=p.data.duplicate(true)
	verify(p.workshop("Pistol","craft")!="" and p.data==original,"reject unknown recipe")
	for id in Catalog.PARTS:
		verify(p.workshop(id,"craft")=="" and p.data.stash[id]==1,"craft "+id)
		verify(p.workshop(id,"pack")=="" and p.data.kit[id]==1,"pack "+id)
		verify(p.workshop(id,"pack")!="","no duplicate equip")
	verify(p.data.stash.is_empty(),"exact cost")
	verify(p.workshop("Grip","craft")!="","insufficient materials")
	var loaded=Profile.new()
	loaded.path=p.path
	verify(loaded.restore() and loaded.data.kit==p.data.kit,"restore")
	for gun in Catalog.GUNS:
		var before=Catalog.GUNS[gun].duplicate()
		var stats=Catalog.weapon_stats(gun,p.data.kit,0)
		verify(is_equal_approx(stats.kick,before.kick*.75) and is_equal_approx(stats.spread,before.spread*.7) and is_equal_approx(stats.reload,before.reload*.8) and is_equal_approx(stats.damage,before.damage*1.12) and stats.noise<Catalog.weapon_stats(gun,{},0).noise and before==Catalog.GUNS[gun],"stats "+gun)
	verify(p.deploy() and p.workshop("Sight","remove")!="","no raid crafting")
	p.move_item(p.bag,p.secure,"Sight")
	verify(p.finish("Death",42) and p.data.stash=={"Sight":1},"pouch kept and rest lost")
	verify(loaded.deploy() and loaded.finish("Extracted",40) and loaded.data.stash.size()==5,"extract all")
	loaded.data.kit={"Battery":loaded.capacity({})}
	verify(loaded.workshop("Sight","pack")!="" and loaded.data.stash.Sight==1,"respect capacity")
	loaded.data.kit={}
	verify(loaded.workshop("Sight","pack")=="" and loaded.workshop("Sight","remove")=="" and loaded.data.stash.Sight==1,"remove")
	loaded.data.stash.Scrap=3
	loaded.path="user://missing-directory/bench.json"
	var saved=loaded.data.duplicate(true)
	verify(loaded.workshop("Sight","craft")!="" and saved==loaded.data,"rollback on failed save")
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://test-bench-scene.json"
	game.menus.profile=game.profile
	game.profile.data.stash={"Scrap":3}
	game.menus.change("Treehouse")
	for line in ["Workshop","Craft","Fit"]:
		for node in game.menus.frame.get_children():
			if node is Button and node.text==line:
				node.pressed.emit()
				break
	verify(game.profile.data.kit=={"Sight":1},"UI crafting and fitting")
	for i in Catalog.GUNS.size(): game.menus.cycle_preview(1)
	game.back()
	verify(game.menus.state=="Treehouse" and game.portrait.parts.has("Sight"),"return to lobby")
	game.profile.data.kit={"Pistol":1,"Seeds":20,"Grip":1,"Quick loader":1,"Royal resin":1}
	game.deploy()
	await physics_frame
	var player=game.raid.player
	player.shoot(false)
	verify(is_equal_approx(game.raid.bullets.back().power,27*1.12),"actual shot damage")
	player.reload()
	verify(is_equal_approx(player.busy,1.3*.8),"actual reload time")
	game.profile.move_item(game.profile.bag,game.profile.secure,"Grip")
	player.sync()
	verify(not player.model.parts.has("Grip") and player.model.parts.has("Quick loader"),"model follows pouch")
	print(passed," passed / ",errors," failed")
	quit(errors)
