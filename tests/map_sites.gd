extends SceneTree

var errors=0
func _initialize():
	if not "--test-profile" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(ok,what):
	if not ok:
		errors+=1
		printerr("FAIL ",what)

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://map-sites.json"
	game.profile.data.easy=true
	game.deploy()
	game.set_physics_process(false)
	var r=game.raid
	var p=r.player
	var sites=r.sites
	await physics_frame
	var boxes=r.forest.caches.filter(func(e): return e.has("alarm"))
	check(boxes.size()==4,"four marked cases")
	for entry in boxes:
		var id=entry.alarm
		var point=entry.object.position
		check(sites.POINTS[id-1]==Oakwood.flat(point) and sites.LAYERS[id-1]==r.levels.layer(point),"map and physical site agree")
		p.position=point+Vector3.BACK*1.35
		p.view(0)
		r.contextual()
		check(r.near==entry and r.prompt.begins_with("Alarmed") and not r.auto_pickup(),"manual interaction at "+entry.place)
		check(not r.take_all(entry,{},"unknown") and sites.status(r,id)<0,"failed pickup is quiet")
		var loot={}
		check(r.take_all(entry,loot,sites.GUNS[id-1]) and loot.has(sites.GUNS[id-1]),"gun recovered")
		check(sites.status(r,id)==12 and not entry.has("alarm"),"alarm rings once")
		r.clock.elapsed+=3
		r.take_all(entry,loot)
		check(sites.status(r,id)==9,"leftover ammo does not retrigger")
		game.menus.change("Map")
		game.hud.chart=sites.LAYERS[id-1]
		game.hud.queue_redraw()
		await process_frame
		game.menus.change("")
		r.clock.elapsed+=10
		check(sites.status(r,id)==0,"alarm expires")
	p.position=r.levels.Colony.CENTER
	r.levels.update(r,.016)
	check(r.location=="Amber Vault","discovery")
	game.squad.forest=r.forest
	var decks=[[],game.squad.collision_map(54),game.squad.collision_map(-20)]
	check(decks[1].size()>30 and decks[2].size()>30,"both wall layers exported")
	var out=OS.get_environment("OAK_MAP_WALLS")
	if out!="":
		var file=FileAccess.open(out,FileAccess.WRITE)
		file.store_string(JSON.stringify({"walls":game.squad.collision_map(),"layerWalls":decks}))
		file.close()
	print("Four sites, manual loot, cooldowns and layer geometry: ",errors," failures")
	quit(errors)
