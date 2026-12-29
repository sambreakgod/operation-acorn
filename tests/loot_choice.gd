extends SceneTree

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	seed(171)
	var fresh=Profile.new()
	fresh.path="user://automation.json"
	fresh.data.easy=true
	fresh.save()
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.menus.change("Extraction")
	game.deploy()
	game.set_physics_process(false)
	var r=game.raid
	var entry
	for cache in r.forest.caches:
		if cache.place=="Forward supply":
			entry=cache
			break
	assert(entry)
	entry.items={"Scatter":1,"Cones":12}
	r.player.position=entry.object.position+Vector3(0,.3,1.1)
	r.player.velocity=Vector3.ZERO
	await physics_frame
	r.contextual()
	assert(is_same(r.near,entry))
	assert(not r.auto_pickup())
	var before=r.profile.bag.duplicate(true)
	r.interact()
	assert(game.menus.state=="Salvage" and r.profile.bag==before)
	game.menus.Salvage.collect(game.menus,entry,"Cones",1)
	assert(entry.items=={"Scatter":1,"Cones":11})
	assert(r.profile.bag.get("Cones",0)==before.get("Cones",0)+1)
	assert(not r.profile.bag.has("Scatter"))
	game.back()
	assert(game.menus.state=="" and entry.items.has("Scatter"))
	r.interact()
	game.menus.Salvage.collect(game.menus,entry,"Scatter")
	assert(r.profile.bag.has("Scatter") and entry.items=={"Cones":11})
	game.menus.Salvage.collect(game.menus,entry,"Cones")
	assert(not r.forest.caches.has(entry) and game.menus.state=="")
	print("PASS crate inspection, selective stack counts, leave and revisit in Easy mode")
	game.queue_free()
	await process_frame
	quit()
