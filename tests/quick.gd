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
	var clock=RaidClock.new(true)
	clock.advance(420,false,true)
	check(clock.phase()=="Dusk" and clock.sky_time()==1440,"seven minute dusk")
	clock.advance(30,false,true)
	check(clock.phase()=="Queen awake","queen")
	clock.advance(60,false,true)
	check(clock.phase()=="Night" and clock.sky_time()==1620,"night")
	clock.advance(30,false,true)
	check(clock.phase()=="Final call","warning")
	clock.advance(30,false,true)
	check(clock.call_bird(0) and clock.advance(29.99,true,true)=="" and clock.advance(.01,true,true)=="Extracted","last call")
	clock=RaidClock.new(true)
	clock.advance(570.01,true,true)
	check(not clock.call_bird(1) and clock.advance(30,true,true)=="Left behind","timeout")
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.menus.profile=game.profile
	game.profile.path="user://quick-test.json"
	game.menus.change("Extraction")
	for btn in game.menus.frame.get_children():
		if btn is Button and btn.text.begins_with("Quick raid"):
			btn.pressed.emit()
			break
	var copy=Profile.new()
	copy.path=game.profile.path
	check(copy.restore() and copy.data.quick and not copy.data.auto_fire,"duration saved with opt-in fire")
	game.menus.first.pressed.emit()
	game.set_physics_process(false)
	var r=game.raid
	var p=r.player
	var events=r.events
	await physics_frame
	check(r.clock.duration==600,"short raid from title")
	r.clock.elapsed=14
	events.tick(r,.01)
	check(is_instance_valid(events.courier) and events.drop_count==1,"bird inbound")
	r.clock.elapsed=21
	events.tick(r,.01)
	check(events.canopy.visible and events.parcel.position.y>events.goal.y,"parachute released")
	r.clock.elapsed=26
	events.tick(r,.01)
	var entry=r.forest.caches.back()
	check(entry.place=="Bird delivery" and entry.items.has("Rifle"),"crate delivered")
	r.take_all(entry,game.profile.bag)
	events.tick(r,.01)
	check(events.drop_points().is_empty() and game.profile.bag.Rifle==1 and game.profile.bag.Pack==1,"collected once")
	r.clock.elapsed=139
	events.tick(r,.01)
	check(events.hunting() and events.champion.gear.has("Amber"),"crowned hunt")
	r.damage(events.champion,1000,p.position,true)
	check(not events.hunting() and r.forest.caches.back().items.has("Quick loader"),"hunt loot")
	r.clock.elapsed=325
	events.tick(r,.01)
	r.clock.elapsed=338
	events.tick(r,.01)
	check(events.drop_count==2 and r.forest.caches.back().items.has("Blaster"),"second delivery")
	var base=Vector3(0,65,75)
	r.forest.solid(base-Vector3.UP*.1,Vector3(30,.2,30))
	p.position=base+Vector3.UP*6
	p.velocity=Vector3.DOWN*6
	var cmd=game.controls.sample(.016)
	cmd.jump_held=true
	await physics_frame
	p.tick(.016,cmd)
	check(p.gliding and p.sail.visible and p.velocity.y> -4,"glider opens")
	cmd.jump_held=false
	p.tick(.016,cmd)
	check(not p.sail.visible and p.velocity.y< -4,"release to fall")
	p.position=base
	p.velocity=Vector3.ZERO
	p.pitch=0
	cmd.aim_held=true
	for i in 40: p.tick(.016,cmd)
	var foe=r.spawn("Stag",p.camera.global_position-p.camera.global_basis.z*10-Vector3.UP*.775)
	await physics_frame
	var ammo=p.rounds(p.weapon)
	for i in 15: p.tick(.016,cmd)
	check(p.rounds(p.weapon)==ammo,"auto fire defaults off")
	game.profile.data.auto_fire=true
	var wall=r.forest.solid(base+Vector3(0,1.5,-3),Vector3(5,4,.3))
	await physics_frame
	for i in 14: p.tick(.016,cmd)
	check(not p.on_target and p.rounds(p.weapon)==ammo,"no firing through cover")
	wall.queue_free()
	await physics_frame
	for i in 12: p.tick(.016,cmd)
	check(p.rounds(p.weapon)==ammo-1 and r.bullets.size()==1,"visible target fires one projectile")
	p.reload()
	p.sync()
	p.select("Rifle")
	check(p.weapon=="Rifle" and p.busy==0 and p.loaded.Sling==4,"switch cancels reload")
	r.clock.elapsed=450
	r.milestones(419)
	check(is_instance_valid(r.queen),"queen in short raid")
	p.position=base+Vector3(7,.05,0)
	p.velocity=Vector3.ZERO
	p.yaw=0
	cmd.aim_held=false
	game.profile.data.auto_sprint=true
	r.forest.solid(base+Vector3(7,.74,-3),Vector3(4,1.48,3))
	await physics_frame
	for i in 10: p.tick(.016,game.controls.sample(.016))
	var grabbed=false
	for i in 33:
		var run=game.controls.sample(.016)
		run.move=Vector2.UP
		p.tick(.016,run)
		grabbed=grabbed or not p.grip.path.is_empty()
	check(grabbed and p.position.y>base.y+1.4,"automatic sprint and mantle")
	p.position=r.forest.beacons[0].position+Vector3.BACK*2
	p.velocity=Vector3.ZERO
	r.contextual()
	r.interact()
	check(r.clock.beacon==0 and is_instance_valid(r.bird),"actual beacon call")
	r.clock.elapsed=479.99
	r.tick(.02,game.controls.sample(.02))
	check(r.outcome=="Extracted" and game.profile.report.time==480 and game.profile.data.stats.night==1,"real time and night credit")
	print(passed," passed / ",errors," failed")
	quit(errors)
