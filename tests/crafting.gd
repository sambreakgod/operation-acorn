extends SceneTree
var checks=0
var failures=0

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(ok,line):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",line)

func run():
	var p=Profile.new()
	p.path="user://craft-check.json"
	for tab in Catalog.RECIPES:
		for id in Catalog.RECIPES[tab]:
			var spec=Catalog.RECIPES[tab][id]
			p.data.stash=spec[1].duplicate()
			var original=p.data.stash.duplicate()
			check(p.craft(tab,id,2)!="" and p.data.stash==original,id+" no partial spend")
			check(p.craft(tab,id)=="" and p.data.stash=={id:spec[0]},id+" recipe")
			var disk=Profile.new()
			disk.path=p.path
			check(disk.restore() and disk.data.stash==p.data.stash,id+" restored")
	p.data.stash={"Fibre":6}
	p.data.kit={"Battery":28}
	check(p.craft("Medicine","Bandage",2,true)!="" and p.data.stash.Fibre==6,"full pack")
	p.data.kit={}
	for n in [-1,0,1.5,11]:
		check(p.craft("Medicine","Bandage",n)!="" and p.data.stash.Fibre==6,"batch bounds")
	check(p.craft("Medicine","Bandage",2,true)=="" and p.data.kit.Bandage==4 and p.data.stash.is_empty(),"batch to kit")
	p.data.stash={"Seeds":12}
	p.active=true
	check(p.craft("Medicine","Energy nut")!="","blocked during raid")
	p.active=false
	p.path="user://missing-crafting-dir/no.json"
	check(p.craft("Medicine","Energy nut",2,true)!="" and not p.data.kit.has("Energy nut") and p.data.stash.Seeds==12,"failed save rollback")
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://bench-ui.json"
	game.menus.profile=game.profile
	var ui=game.menus
	ui.change("Treehouse")
	for btn in ui.frame.get_children():
		if btn is Button and btn.text.begins_with("Crafting"): btn.pressed.emit()
	check(ui.state=="Crafting","direct access")
	for tab in Catalog.RECIPES:
		for id in Catalog.RECIPES[tab]:
			ui.bench.choose(ui,tab,id)
			check(ui.bench.selected==id,"recipe card")
	ui.bench.choose(ui,"Medicine","Energy nut")
	ui.bench.adjust(ui,2)
	for btn in ui.frame.get_children():
		if btn is Button and btn.text=="Craft & pack": btn.pressed.emit()
	check(game.profile.data.kit.get("Energy nut")==2 and game.profile.data.stash.Seeds==18,"button")
	game.back()
	check(ui.state=="Treehouse","return")
	ui.change("Workshop")
	ui.change("Crafting")
	game.back()
	check(ui.state=="Workshop","back to workshop")
	game.deploy()
	var r=game.raid
	check(r.forest.loot("Mushroom Grove")["Wild honey"]==2 and r.forest.loot("The Fallen Log")["Spider silk"]==2,"material caches")
	for unit in r.enemies:
		if unit.kind=="Spider": check(unit.gear.has("Spider silk"),"silk drop")
		if unit.kind in ["Ladybird","Stag"]: check(unit.gear.has("Beetle shell"),"shell drop")
	for entry in r.forest.caches:
		if entry.place=="Forward supply":
			check(r.take_all(entry,game.profile.bag,"Fibre"),"gather")
			break
	check(game.profile.finish("Extracted",65) and game.profile.craft("Medicine","Bandage")=="" and game.profile.data.stash.Bandage==2,"extract and craft")
	game.queue_free()
	await process_frame
	print(checks," checks / ",failures," failures")
	quit(failures)
