extends SceneTree
var failures=0

func _initialize():
	if not "--test-profile" in OS.get_cmdline_user_args():
		quit(2)
		return
	start.call_deferred()

func check(ok,label):
	if not ok:
		failures+=1
		printerr("FAIL ",label)
	else: print("PASS ",label)

func start():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://trail-test.json"
	game.menus.profile=game.profile
	game.deploy()
	var r=game.raid
	var w=r.forest
	var p=r.player
	for u in r.enemies: u.queue_free()
	r.enemies.clear()
	r.rivals.clear()
	await physics_frame
	for i in 8:
		var title=Oakwood.Trail.SITES.keys()[i]
		var q=Oakwood.Trail.SITES[title]
		var pad=w.trail.pads[i]
		check(w.caches.any(func(c): return c.place==title and not c.items.is_empty()),title+" loot")
		p.position=pad+Vector3.UP*.35
		p.velocity=Vector3.ZERO
		p.stamina=100
		for step in 16: await physics_frame
		check(p.is_on_floor() and r.location==title,title+" floor and discovery")
		game.controls.taps.jump=true
		for step in 4: await physics_frame
		check(p.velocity.y>13 and Oakwood.flat(p.velocity).dot(-q.normalized())>18,title+" launch")
		for step in 80: await physics_frame
		check(Oakwood.flat(p.position).length()<Oakwood.flat(pad).length()-14,title+" return")
	for x in [-127,127]:
		for z in [-127,127]:
			var pos=Oakwood.at(Vector2(x,z))
			check(not r.ray(pos+Vector3.UP,pos-Vector3.UP).is_empty(),"ground at "+str(pos))
	print("Outer Trail failures ",failures)
	quit(1 if failures else 0)
