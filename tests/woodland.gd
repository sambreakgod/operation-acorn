extends SceneTree
var game
var raid
var p
var errors=0
var passes=0

func _initialize():
	if not "--test-profile" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(ok,line):
	if ok: passes+=1
	else:
		printerr("FAIL ",line)
		errors+=1

func clear_actors():
	for unit in raid.enemies: unit.queue_free()
	raid.rivals.clear()
	raid.enemies.clear()

func wait_frames(n):
	for i in n: await physics_frame

func run():
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	var profile=Profile.new()
	profile.path="user://wildlife-test.json"
	game.profile=profile
	game.menus.profile=profile
	var old=profile.data.duplicate(true)
	old.erase("pet")
	check(profile.validated(old) and old.pet=="Rabbit","older saves get a deck companion")
	game.menus.change("Treehouse")
	game.menus.cycle_pet()
	check(profile.data.pet=="Hedgehog" and game.companion.visible,"select companion")
	game.menus.change("Walk")
	await wait_frames(18)
	check(game.companion.position.distance_to(game.portrait.position)<1.8,"companion follows")
	game.menus.change("Treehouse")
	game.deploy()
	raid=game.raid
	p=raid.player
	clear_actors()
	await wait_frames(6)
	var animal=raid.wildlife.residents[0]
	var before=animal.node.position
	p.shoot(false)
	check(animal.fear>0 and raid.wildlife.residents[5].fear==0,"a shot startles only nearby wildlife")
	await wait_frames(22)
	check(animal.node.position.distance_to(before)>.5,"animal flees")
	raid.sky.offset=0
	raid.clock.elapsed=100
	await wait_frames(14)
	check(raid.sky.drops.emitting and raid.sky.phase=="Showers","rain on the approach")
	raid.clock.elapsed=170
	await wait_frames(4)
	check(not raid.sky.drops.emitting and raid.sky.phase=="Mist","mist following a shower")
	raid.reinforcement=600
	raid.clock.elapsed=366
	for den in Oakwood.DENS.values():
		p.position=Oakwood.at(den+Vector2(0,16))+Vector3.UP*.3
		p.velocity=Vector3.ZERO
		p.yaw=0
		await wait_frames(15)
		Input.action_press("forward")
		for i in 250:
			await physics_frame
			if p.position.z<den.y+.62: break
		Input.action_release("forward")
		await wait_frames(15)
		print("Cellar ",p.position," ",raid.prompt)
		check(p.position.y< -4 and raid.near and raid.near.place=="Alarm lockbox","descend ramp to alarm")
		check(raid.sky.sheltered and not raid.sky.drops.visible,"roof keeps rain out")
		# The moving convoy may already be on patrol after the weather clock jumps.
		var before_alarm=raid.enemies.size()
		raid.interact()
		var responders=raid.enemies.slice(before_alarm)
		check(responders.size()==2 and responders[0].kind=="Ant" and responders[1].kind=="Stag" and responders.all(func(unit): return unit.memory>0),"alarm brings guards")
		clear_actors()
		p.yaw=PI
		Input.action_press("forward")
		await wait_frames(210)
		Input.action_release("forward")
		check(p.position.z>den.y+14 and p.position.y> -3,"leave cellar on foot")
	check(profile.bag.has("Tactical plan") and profile.bag.has("Precision plan"),"both plans recovered")
	check(not profile.move_item(profile.bag,profile.secure,"Tactical plan"),"plans are at risk")
	var rival=raid.spawn("Rival",Oakwood.at(Vector2(0,71))+Vector3.UP*.1)
	p.position=Oakwood.at(Vector2(0,66))+Vector3.UP*.2
	rival.weapon="Rifle"
	rival.gear={"Rifle":1,"Seeds":2}
	rival.tactics.magazine=1
	rival.target=p
	rival.tactics.shoot(rival)
	check(rival.gear.Seeds==1 and rival.tactics.magazine==0,"rival expends one round")
	rival.tactics.shoot(rival)
	check(rival.tactics.reload_left>0 and rival.gear.Seeds==1,"rival cannot fire empty")
	rival.tactics.tick(rival,3)
	check(rival.tactics.magazine==1,"reload limited by stock")
	rival.goal=p.position
	rival.tactics.plan_flank(rival)
	check(rival.tactics.flank_time>0 and absf(rival.tactics.flank.x)>3,"rival finds a flank")
	rival.gear["Precision plan"]=1
	rival.tactics.scavenge(rival)
	check(rival.tactics.destination in raid.forest.beacons and rival.tactics.leaving,"prioritise extracting blueprints")
	rival.position=rival.tactics.destination.position+Vector3.RIGHT*2
	rival.tactics.tick(rival,20)
	rival.seen=true
	rival.tactics.tick(rival,.25)
	check(rival.exit_time==0 and not rival.dead,"combat interrupts rival extraction")
	rival.seen=false
	rival.tactics.tick(rival,30)
	check(rival.dead,"rival leaves after holding beacon")
	clear_actors()
	p.position=Oakwood.at(Vector2(17,61))+Vector3.UP*.1
	raid.contextual()
	raid.interact()
	raid.clock.elapsed=raid.clock.arrival-.04
	await wait_frames(9)
	check(raid.outcome=="Extracted" and raid.flight.feathers.size()==18 and p.camera.top_level,"cinematic rescue")
	await wait_frames(160)
	check(game.menus.state=="Results","return from rescue")
	var saved=Profile.new()
	saved.path=profile.path
	saved.restore()
	check(saved.data.pet=="Hedgehog" and saved.data.stash.has("Precision plan"),"save keeps plan and companion")
	check(saved.workshop("Cannon plan","craft")!="","cannot craft missing plan")
	for id in Catalog.PLANS:
		var spec=Catalog.PLANS[id]
		if id=="Cannon plan": saved.data.stash[id]=1
		for part in spec.cost: saved.data.stash[part]=spec.cost[part]
		check(saved.workshop(id,"craft")=="" and saved.data.stash.get(spec.gun,0)==1 and saved.data.stash[id]==1,"craft "+id)
		check(saved.workshop(id,"craft")!="" and saved.data.stash.get(spec.gun,0)==1,"no duplicate "+id)
	saved.deploy()
	saved.bag["Tactical plan"]=1
	saved.finish("Killed in action",80)
	check(saved.data.stash["Tactical plan"]==1,"death loses carried plan")
	print(passes," passed / ",errors," failed")
	quit(errors)
