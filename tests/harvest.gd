extends SceneTree

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	start.call_deferred()

func start():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	var p=Profile.new()
	game.profile=p
	game.menus.profile=p
	p.path="user://harvest-test.json"
	p.data.kit={"Pistol":1}
	var old=p.data.duplicate(true)
	old.stats.erase("harvest")
	assert(p.validated(old))
	assert(not p.deploy(1))
	assert(p.deploy(0))
	p.finish("Abandoned",0)
	assert(p.data.stats.harvest==0)
	game.menus.story_menu()
	game.deploy(0,0)
	var r=game.raid
	r.exit_index=0
	r.interact()
	assert(r.clock.beacon==-1)
	for i in 7:
		print("Test chapter ",i+1)
		if i:
			assert(p.deploy(i))
			r.story=preload("res://scripts/game/harvest.gd").new(i)
			r.story.begin(r)
		var s=r.story
		if i==0:
			for entry in r.forest.caches:
				if entry.place=="Forward supply":
					r.near=entry
					r.interact()
					break
		if i==5:
			r.clock.elapsed=61
			r.milestones(34)
		for n in 4:
			if s.ready: break
			r.player.position=s.point
			if is_instance_valid(s.target): r.damage(s.target,5000,r.player.position,true,true)
			s.tick(r)
		assert(s.ready)
		if i<6: p.finish("Extracted",90)
		else:
			r.exit_index=0
			r.interact()
			assert(r.clock.beacon==0)
			r.end("Extracted")
		game.menus.change("Results")
		assert(p.data.stats.harvest==i+1)
		assert(p.data.kit=={"Pistol":1})
		assert(p.validated(p.data.duplicate(true)))
	var loaded=Profile.new()
	loaded.path=p.path
	assert(loaded.restore() and loaded.data.stats.harvest==7)
	var coins=p.data.coins
	assert(p.deploy(6))
	p.finish("Extracted",10)
	assert(coins==p.data.coins and p.data.stash.Royal==1)
	game.menus.story_menu()
	game.menus.change("Wardrobe")
	game.menus.try_style("Outfit","Veteran")
	assert(game.portrait.veteran)
	print("Harvest tests passed")
	game.queue_free()
	await process_frame
	quit()
