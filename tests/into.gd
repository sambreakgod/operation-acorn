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
	game.profile.path="user://into-test.json"
	game.menus.profile=game.profile
	game.deploy()
	game.set_physics_process(false)
	var r=game.raid
	var p=r.player
	var v=r.vaults
	var ui=game.menus
	var fox=r.enemies.filter(func(u):return u.kind=="Fox")[0]
	fox.choose_target()
	var first=fox.goal
	fox.patrol=0
	fox.choose_target()
	check(first.distance_to(fox.goal)>6,"roving fox")
	for u in r.enemies: u.queue_free()
	r.enemies.clear()
	r.rivals.clear()
	await physics_frame
	check(v.rooms.size()==2 and v.calls.size()==3,"two locked cellars")
	for i in 2:
		var room=v.rooms[(v.priority+i)%2]
		var other=v.rooms[(v.priority+1-i)%2]
		p.position=room.face+Vector3.BACK*1.32
		r.contextual()
		r.interact()
		check(not room.open and r.blocked(room.face+Vector3(0,1,2),room.face+Vector3(0,1,-2)),"sealed")
		p.position=room.point+Vector3.BACK
		r.contextual()
		r.interact()
		check(room.held and not room.open,"market key")
		if i==0:
			p.position=other.face+Vector3.BACK
			r.contextual()
			r.interact()
			check(not other.open and room.held,"wrong key")
		p.position=room.face+Vector3(.94,0,1.24)
		r.contextual()
		r.interact()
		var cache=r.forest.caches.back()
		check(room.open and not room.held and cache.get("vault",false),"open and spend key")
		check(cache.items.has("Royal resin")==bool(i==0),"priority loot")
		r.interact()
		check(r.forest.beacons.size()==4+i and game.profile.report.vaults==i+1,"no repeated unlock")
		await physics_frame
		check(not r.blocked(room.face+Vector3(0,1,1),room.face+Vector3(0,1,-2)),"open passage")
		p.yaw=0
		p.velocity=Vector3.ZERO
		var c=game.controls.sample(.016)
		c.move=Vector2.UP
		for j in 54: p.tick(.016,c)
		r.contextual()
		check(p.position.z<room.face.z-1 and is_same(r.near,cache) and not r.auto_pickup(),"walk inside")
		ui.change("Pack")
		ui.Salvage.inspect_loot(ui)
		ui.Salvage.toggle(ui)
		ui.Salvage.select_item(ui,"Amber")
		check(ui.inspected=="Amber" and cache.items.Amber==1 and cache.has("lid"),"inspection preserves items")
		ui.Salvage.collect(ui,cache,"Amber")
		ui.Salvage.collect(ui,cache,"Amber")
		check(game.profile.bag.Amber==i+1,"no repeated pickup")
		ui.change("")
	p.position=r.forest.beacons[3].position+Vector3.RIGHT
	r.contextual()
	r.interact()
	check(r.clock.beacon==3 and v.responder and v.responder.kind=="Fox","alternate beacon")
	r.clock.advance(7,true,true)
	v.tick(r)
	check(v.pulse and v.responder.memory>0,"respond to flare")
	r.clock.advance(23,false,true)
	v.tick(r)
	check(r.clock.beacon<0 and not v.flare_node and game.profile.active,"missed bird")
	r.tick(.016,game.controls.sample(.016))
	r.contextual()
	r.interact()
	r.clock.elapsed=r.clock.arrival-.01
	r.tick(.016,game.controls.sample(.016))
	check(r.outcome=="Extracted" and game.profile.data.stash.Amber==2,"extract at market")
	check(not game.profile.finish("Extracted",65) and game.profile.data.stash.Amber==2,"one payout")
	check(game.profile.construct("Courier loft") and not game.profile.construct("Courier loft"),"loft cost once")
	var saved=Profile.new()
	saved.path=game.profile.path
	check(saved.restore() and saved.data.stash.Amber==1 and "Courier loft" in saved.data.rooms,"durable upgrade")
	game.return_home()
	ui.change("Walk")
	game.walk.tick(.016)
	check(game.walk.deck.runners.size()==2,"loft adds second courier")
	ui.change("Treehouse")
	game.deploy()
	r=game.raid
	v=r.vaults
	check(v.deadline==270 and v.calls.size()==3 and not v.rooms[0].held,"new raid loft and reset")
	var old=v.priority
	r.clock.elapsed=r.clock.dusk
	v.tick(r)
	check(v.night_rush and v.priority!=old and v.deadline==r.clock.night,"dusk changes village")
	var late=v.rooms[v.priority]
	r.player.position=late.point+Vector3.RIGHT
	r.contextual()
	r.interact()
	r.player.position=late.face+Vector3.BACK*1.2
	r.contextual()
	r.interact()
	check(r.forest.caches.back().items.has("Royal"),"golden night reward")
	r.end("Killed in action")
	check(not game.profile.data.stash.has("Royal"),"no payout on death")
	print(passed," passed / ",errors," failed")
	quit(errors)
