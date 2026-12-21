extends SceneTree
var game
var failures=0

func _initialize():
	if not "--test-profile" in OS.get_cmdline_user_args():
		quit(2)
		return
	begin.call_deferred()

func begin():
	var fresh=Profile.new()
	fresh.path="user://automation.json"
	fresh.save()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.deploy()
	var raid=game.raid
	# Route checks isolate static geometry from mobile actors.
	for foe in raid.enemies:
		foe.queue_free()
	raid.enemies.clear()
	raid.rivals.clear()
	await route("Lantern Row",Vector2(72,31),Vector2(72,-15))
	await route("Vault tunnel",Vector2(82,26),Vector2(82,-26))
	await route("Hidden armoury",Vector2(82,0),Vector2(86.5,0))
	await route("Fallen Log",Vector2(12,44),Vector2(12,24))
	await route("Colony north",Vector2(-38,-8),Vector2(-38,-52))
	await route("Colony east",Vector2(-60,-30),Vector2(-16,-30))
	await route("Crown branch",Vector2(6,0),Vector2(12,0),6.15)
	for i in raid.forest.beacons.size():
		raid.player.position=raid.forest.beacons[i].position+Vector3.RIGHT*1.42
		raid.contextual()
		if raid.exit_index!=i:
			printerr("FAIL beacon ",i)
			failures+=1
	print("Route failures ",failures)
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)

func route(label,from,to,y=null):
	var p=game.raid.player
	p.position=Oakwood.at(from)+Vector3.UP*.31
	if y!=null: p.position.y=y
	p.velocity=Vector3.ZERO
	p.yaw=atan2(from.x-to.x,from.y-to.y)
	for i in 14: await physics_frame
	Input.action_press("forward")
	var low=p.position.y
	for i in int(60*from.distance_to(to)/3.5):
		await physics_frame
		low=min(low,p.position.y)
		if Oakwood.flat(p.position).distance_to(to)<.5: break
	Input.action_release("forward")
	print(label,"  end ",p.position,"  min height ",low)
	if Oakwood.flat(p.position).distance_to(to)>.6 or (y!=null and low<5.85) or (label.begins_with("Colony") and low> -4.5):
		failures+=1
		printerr("FAIL ",label)
