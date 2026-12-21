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
	game.profile.path="user://alive-test.json"
	game.profile.data.easy=false
	game.deploy()
	game.set_physics_process(false)
	var r=game.raid
	var p=r.player
	var dt=1.0/60
	var w=r.forest
	await physics_frame
	check(r.enemies.size()==22 and r.rivals.size()==8,"Standard opening roster including eight rivals")
	var warden=r.enemies.filter(func(u): return u.kind=="Centipede")[0]
	check(warden.visual.hunter.plates.size()==8 and warden.elite,"armoured tunnel warden")
	var tail=warden.position+Vector3(.0,.47,3.4)
	check(r.ray(tail+Vector3.RIGHT*2,tail,3).get("collider")==warden,"tail hit maps to warden")
	warden.choose_target()
	check(warden.goal.z==11,"patrol through tunnel")
	for unit in r.enemies: unit.queue_free()
	r.enemies.clear()
	r.rivals.clear()
	await physics_frame
	var vault=w.caches.filter(func(c): return c.place=="Glow vault")[0]
	p.position=Vector3(86.5,-4.98,0)
	r.contextual()
	check(r.near==vault and vault.has("radiance"),"reachable luminous armoury")
	r.interact()
	check(game.profile.bag.has("Tactical") and not w.caches.has(vault),"loot the vault")
	r.sky.offset=0
	r.clock.elapsed=113
	w.cycle(113,p.position)
	r.sky.tick(r)
	check(r.sky.phase=="Thunderstorm" and r.sky.sheltered and not r.sky.drops.visible,"sheltered storm")
	var base=Vector3(0,23,65)
	w.solid(base-Vector3.UP*.1,Vector3(48,.2,54))
	p.position=base
	await physics_frame
	for i in 5: p.tick(dt,game.controls.sample(dt))
	r.clock.elapsed=125
	w.cycle(125,p.position)
	r.sky.tick(r)
	check(r.sky.drops.visible and r.sky.storm.lightning.visible,"exposed storm")
	game.profile.data.options.Shake=0
	r.sky.tick(r)
	check(not r.sky.storm.lightning.visible,"motion settings disable lightning")
	r.clock.elapsed=127
	r.sky.tick(r)
	check(r.sky.storm.thunder_at==INF,"delayed thunder once")
	r.clock.elapsed=166
	r.sky.tick(r)
	check(r.sky.storm.fog.visible and w.drift.node.visible and w.drift.active>0 and not r.sky.drops.visible,"mist and autumn leaves")
	var ev=r.events
	ev.ambush_at=25
	ev.ambush(r,50)
	check(ev.swarmed and r.enemies.is_empty(),"overdue warning cannot ambush")
	ev.swarmed=false
	ev.ambush_at=50
	ev.nest=base+Vector3.FORWARD*12
	ev.contact=base
	ev.ambush(r,49)
	check(r.enemies.is_empty(),"wait for warning to expire")
	ev.ambush(r,50)
	ev.ambush(r,51)
	check(r.enemies.size()==3 and r.enemies[0].kind=="Wasp" and r.enemies[2].kind=="Hornet","one swarm")
	var hornet=r.enemies[2]
	hornet.position=base+Vector3(0,1,-9)
	hornet.think=0
	hornet.tick(dt)
	check(hornet.dart_warning>0 and r.bullets.is_empty(),"hornet telegraph")
	for i in 42: hornet.tick(dt)
	check(r.bullets.size()==1,"hornet launches dart")
	var mantis=r.spawn("Mantis",base+Vector3(0,0,4))
	mantis.think=0
	mantis.tick(dt)
	check(mantis.windup>0 and mantis.visual.hunter.blades.size()==2,"mantis prepares lunge")
	var shot={"effect":"pulse","blast":5.4,"friendly":true}
	r.Relics.strike(r,shot,mantis.center(),mantis)
	check(mantis.windup==0 and mantis.snared>1,"cannon interrupts lunge")
	var other=r.spawn("Stag",mantis.position+Vector3.RIGHT*3)
	var barrier=w.solid(mantis.position+Vector3(1.5,1,0),Vector3(.25,3,3))
	await physics_frame
	var hp=other.hp
	var gold={"effect":"arc","power":92,"start":base,"friendly":true}
	r.Relics.strike(r,gold,mantis.center(),mantis)
	check(other.hp==hp,"arc stops at cover")
	barrier.queue_free()
	await physics_frame
	r.Relics.strike(r,gold,mantis.center(),mantis)
	check(other.hp<hp and other.hp>0,"arc hits secondary target")
	ev.drop_count=1
	ev.launch(r,base+Vector3.LEFT*4)
	r.clock.elapsed+=12
	ev.fly(r,dt)
	var supply=w.caches.back()
	check(supply.has("radiance") and (supply.items.has("Royal") or supply.items.has("Cannon")),"relic supply")
	var relic="Royal" if supply.items.has("Royal") else "Cannon"
	check(Catalog.weapon_stats(relic,{},0).has("effect"),"legendary effect survives weapon stat calculation")
	ev.hunt(r,base+Vector3.RIGHT*8)
	check(ev.champion.elite and ev.champion.hp==ev.crown_hp,"crowned hunter")
	p.position=w.beacons[0].position+Vector3.RIGHT*2
	r.contextual()
	r.interact()
	r.bird.approach(p.position,p.position,.01,dt)
	r.end("Extracted")
	check(r.bird.grip==0 and r.flight.harness.visible,"open talons over sling")
	r.ending=1.95
	r.flight.frame(r,dt)
	check(r.bird.grip==1 and r.flight.locked and p.position.y>r.flight.pad.y,"lock and lift")
	var saved=Profile.new()
	saved.path=game.profile.path
	check(saved.restore() and saved.data.stash.get("Tactical")==1,"vault loot survives extraction")
	print(passed," passed / ",errors," failed")
	quit(errors)
