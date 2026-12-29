extends SceneTree
var failures=0
var passed=0
var game

func check(result,description):
	if not result:
		printerr("FAIL  ",description)
		failures+=1
	else:
		print("  ok  ",description)
		passed+=1

func _initialize():
	if not "--test-profile" in OS.get_cmdline_user_args():
		printerr("Pass -- --test-profile to use the isolated save")
		quit(2)
		return
	run.call_deferred()

func run():
	seed(107)
	transactions()
	timing()
	touch()
	await integration()
	game.queue_free()
	await frames(10)
	print(passed," passed / ",failures," failed")
	quit(1 if failures else 0)

func frames(n):
	for i in n: await physics_frame

func transactions():
	var p=Profile.new()
	p.path="user://rules.json"
	check(p.save(),"write profile")
	check(not p.buy("Rifle") and p.data.coins==110,"no debt")
	check(p.buy("Cones") and p.data.stash.Cones==6 and p.data.coins==92,"bundle cost")
	check(p.sell("Cones") and not p.data.stash.has("Cones"),"bundle sale")
	check(not p.sell("Cones") and not p.sell("Sling"),"no repeated or free sale")
	check(not p.move_item(p.data.stash,p.data.kit,"Seeds",-1),"reject negative amounts")
	check(p.move_item(p.data.stash,p.data.kit,"Pistol"),"pack from storage")
	check(p.deploy() and not p.deploy(),"single deployment")
	check(not p.move_item({"Scrap":60},p.bag,"Scrap",60),"enforce weight limit")
	check(not p.move_item(p.bag,p.secure,"Dressing"),"no laundering issued kit")
	p.bag.merge({"Battery":1,"Amber":1,"Acorns":14})
	check(p.move_item(p.bag,p.secure,"Battery") and p.move_item(p.bag,p.secure,"Amber"),"secure valuables")
	check(not p.move_item(p.bag,p.secure,"Pistol"),"pouch limit")
	var coins=p.data.coins
	check(p.finish("Killed in action",50) and not p.finish("Extracted",50),"idempotent loss")
	check(p.data.coins==coins and p.data.stash.Amber==1 and not p.data.stash.has("Pistol"),"loss and pouch retention")
	check(p.deploy() and p.bag.Pebbles==30 and p.bag.Sling==1,"free recovery kit")
	p.bag.merge({"Rifle":1,"Acorns":20})
	check(p.finish("Extracted",123) and not p.finish("Extracted",124),"idempotent extraction")
	check(p.data.coins==coins+20 and p.data.stash.Rifle==1 and not p.data.stash.has("Dressing"),"settle once without issued kit")
	check(p.claim("First flight") and not p.claim("First flight"),"contract paid once")
	p.update_jobs()
	p.data.stats.kills+=4
	check(p.claim("Field quota") and not p.claim("Field quota"),"single daily reward")
	Assignments.update(p.data,Time.get_unix_time_from_system()+86401)
	check(Assignments.count(p.data,"Field quota")==0 and not p.data.periods["Field quota"].paid,"next daily window")
	check(p.save(),"save daily window")
	var next=Profile.new()
	next.path=p.path
	check(next.restore() and next.data==p.data,"restart round trip")
	p.save()
	var f=FileAccess.open(p.path,FileAccess.WRITE)
	f.store_string("{}")
	f.close()
	check(next.restore() and next.data==p.data,"recover previous valid save")
	check(not next.validated({"version":1,"coins":-42}),"reject malformed profile")
	f=FileAccess.open(p.path,FileAccess.WRITE)
	f.store_string("{")
	f.close()
	DirAccess.rename_absolute(p.path+".bak",p.path+".tmp")
	check(next.restore() and next.data==p.data,"truncated save recovers interrupted rename")
	next.data.coins=-1
	check(not next.save() and next.restore() and next.data==p.data,"failed retry preserves only valid recovery copy")
	check(next.save(),"recovered profile can save again")

	var base=Profile.new()
	base.path="user://building.json"
	base.data.stash.Scrap=3
	check(base.construct("Medical room") and not base.construct("Medical room"),"one-time construction")
	check(base.deploy() and base.bag.Dressing==2 and not base.data.stash.has("Scrap"),"room benefit and material cost")

func timing():
	var c=RaidClock.new()
	c.advance(1439.99,false,true)
	check(c.phase()=="Daylight","daylight until 24:00")
	c.advance(.01,false,true)
	check(c.phase()=="Dusk","dusk at 24:00")
	c.advance(60,false,true)
	check(c.phase()=="Queen awake","queen at 25:00")
	c.advance(120,false,true)
	check(c.phase()=="Night","night at 27:00")
	c.advance(120,false,true)
	check(c.phase()=="Final call","warning at 29:00")
	c.advance(30,false,true)
	check(c.call_bird(0) and not c.call_bird(1),"call at final instant and reject duplicate")
	check(c.advance(29.99,true,true)=="" and c.advance(.01,true,true)=="Extracted","last-second extraction")
	c=RaidClock.new()
	c.call_bird(2)
	check(c.advance(30,false,true)=="" and c.beacon==-1,"outside pickup fails")
	c.advance(1740.1,false,true)
	check(not c.call_bird(0) and c.advance(30,true,true)=="Left behind","late call denied and timeout")
	c=RaidClock.new()
	c.call_bird(0)
	check(c.advance(30,true,false)=="Killed in action","death wins at pickup")

func touch():
	var controls=Controls.new()
	controls.mobile=true
	controls.buttons={"fire":Vector2(1110,300),"aim":Vector2(1020,300)}
	for i in 4:
		var e=InputEventScreenTouch.new()
		e.index=i
		e.pressed=true
		e.position=[Vector2(110,360),Vector2(780,310),Vector2(1110,300),Vector2(1020,300)][i]
		controls.handle(e,1280)
	for i in 2:
		var drag=InputEventScreenDrag.new()
		drag.index=i
		drag.position=Vector2(110,250) if i==0 else Vector2(783,315)
		drag.relative=Vector2(3,5)
		controls.handle(drag,1280)
	var cmd=controls.sample(.016)
	check(cmd.move.y== -1 and cmd.look.x>3 and cmd.fire_held and cmd.aim_held,"four simultaneous touch inputs")
	var up=InputEventScreenTouch.new()
	up.index=2
	controls.handle(up,1280)
	cmd=controls.sample(.016)
	check(not cmd.fire_held and cmd.aim_held,"independent touch release")

	up.index=3
	controls.handle(up,1280)
	check(controls.sample(.2).aim_held,"tap aim stays engaged")
	controls.reset()
	var mouse=InputEventMouseButton.new()
	mouse.device=InputEvent.DEVICE_ID_EMULATION
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.pressed=true
	controls.handle(mouse,1280)
	check(not controls.sample(.016).has("fire"),"emulated joystick clicks cannot shoot")
	var press=InputEventScreenTouch.new()
	press.pressed=true
	press.index=3
	press.position=controls.buttons.aim
	controls.handle(press,1280)
	controls.sample(.4)
	controls.handle(up,1280)
	check(not controls.sample(.016).aim_held,"hold aim releases on lift")
	press.position=Vector2(120,410)
	controls.handle(press,1280)
	var swipe=InputEventScreenDrag.new()
	swipe.index=3
	swipe.position=Vector2(123,408)
	controls.handle(swipe,1280)
	check(controls.sample(.016).move==Vector2.ZERO,"ignore joystick jitter")
	swipe.position=Vector2(260,410)
	controls.handle(swipe,1280)
	check(not controls.sample(.016).sprint_held,"strafe without accidental sprint")
	swipe.position=Vector2(135,270)
	controls.handle(swipe,1280)
	check(controls.sample(.016).sprint_held,"full forward sprint")
	up.canceled=true
	controls.handle(up,1280)
	check(controls.sample(.016).move==Vector2.ZERO,"cancelled touch stops movement")

func integration():
	var fresh=Profile.new()
	fresh.path="user://automation.json"
	fresh.data.easy=false # Regression coverage for Standard raids with manual looting.
	fresh.save()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(75)
	check(game.menus.state=="Title","boot to title")
	check(game.menus.frame.get_node("Extraction").accessibility_name=="Extraction Shooter","second mode is extraction")
	game.menus.frame.get_node("Extraction").pressed.emit()
	check(game.menus.state=="Extraction","mode card opens raid options")
	for title_page in ["How to play","Settings","Treehouse"]:
		for control in game.menus.frame.get_children():
			if control is Button and control.text==title_page:
				control.pressed.emit()
				break
		check(game.menus.state==title_page,"start page opens "+title_page)
		if title_page!="Treehouse":
			game.back()
			check(game.menus.state=="Extraction","return to raid options")
	check(game.menus.state=="Treehouse","enter headquarters")
	var links={"Traders":"Trading post","Gear room":"Storage","Species":"Operators","Skills":"Skills","Missions":"Contracts","Upgrades":"Construction","Settings":"Settings","Edit gear":"Storage","View missions":"Contracts","‹   Main menu":"Title"}
	for key in links:
		for btn in game.menus.frame.get_children():
			if btn is Button and btn.text.begins_with(key):
				btn.pressed.emit()
				break
		check(game.menus.state==links[key],"lobby button "+key)
		await frames(2)
		if game.menus.state!="Title": game.back()
		else: game.menus.change("Treehouse")
	var spin=InputEventScreenDrag.new()
	spin.relative=Vector2(75,0)
	var angle=game.portrait.rotation.y
	game.menus.rotate_operator(spin)
	check(abs(game.portrait.rotation.y-angle)>.3,"squirrel preview rotates")
	var d=game.profile.data
	game.profile.move_item(d.stash,d.kit,"Pistol",1)
	game.menus.change("Treehouse")
	check(game.portrait.current=="Pistol","preview matches equipped weapon")
	game.menus.change("Extraction")
	game.menus.first.pressed.emit()
	check(game.menus.state=="Deploy" and not game.profile.active,"packed gear opens review before risking kit")
	game.profile.move_item(d.kit,d.stash,"Pistol",1)
	game.back()
	game.menus.first.pressed.emit()
	check(game.menus.state=="Deploy","open deployment")
	game.deploy()
	await frames(32)
	var r=game.raid
	var p=r.player
	check(p.is_on_floor() and r.enemies.size()==22 and r.rivals.size()==8,"grounded with 14 insects and eight Standard rivals")
	# The controls test needs a known sight line and a shotgun, regardless of drop rolls.
	for rival in r.rivals:
		rival.position=Oakwood.at(Vector2(-64+r.rivals.find(rival)*17,-67))+Vector3.UP
		rival.goal=rival.position
	for entry in r.forest.caches:
		if entry.place=="Forward supply": entry.items={"Scatter":1,"Cones":12}
	p.position=Oakwood.at(Oakwood.SPAWNS[0])+Vector3.UP*.35
	p.yaw=0
	p.velocity=Vector3.ZERO
	await frames(30)
	var start=p.position
	for distance in [2.85,7.1,4.4]:
		game.controls.taps.camera=true
		await frames(40)
		check(absf(p.view_distance-distance)<.03,"camera settles at "+str(distance))
	var camera_start=p.camera.global_position
	var heading=p.yaw
	var travel=Vector2.ZERO
	for i in 90:
		var cmd={"move_id":12,"move":Vector2.RIGHT,"aim_held":false,"fire_held":false,"look":Vector2.ZERO}
		p.follow_heading(1.0/60,cmd)
		travel=cmd.move
	check(abs(p.yaw+PI/2)<.001 and travel.distance_to(Vector2.UP)<.001,"held joystick turns camera once without orbiting")
	var cmd_aim={"move_id":13,"move":Vector2.LEFT,"aim_held":true,"fire_held":false,"look":Vector2.ZERO}
	var before_aim=p.yaw
	p.follow_heading(1.0/60,cmd_aim)
	check(p.yaw==before_aim and cmd_aim.move==Vector2.LEFT,"aim preserves strafing")
	p.yaw=heading
	Input.action_press("forward")
	await frames(55)
	Input.action_release("forward")
	await frames(9)
	check((p.camera.global_position-camera_start).distance_to(p.position-start)<.01,"camera tracks player displacement")
	check(start.z-p.position.z>4 and r.near!=null,"movement reaches supply crate")
	game.controls.taps.use=true
	await frames(2)
	check(game.menus.state=="Salvage" and not game.profile.bag.has("Scatter"),"use inspects without looting")
	var crate=r.near
	game.menus.Salvage.collect(game.menus,crate,"Scatter")
	check(game.profile.bag.has("Scatter") and crate.items.Cones==12,"take only selected item")
	game.menus.Salvage.collect(game.menus,crate,"Cones",1)
	check(crate.items.Cones==11,"take only one from stack")
	game.back()
	check(game.menus.state=="" and crate.items.Cones==11,"leave remaining supplies")
	r.interact()
	game.menus.Salvage.collect(game.menus,crate,"Cones")
	check(game.menus.state=="" and not r.forest.caches.has(crate),"collect remaining supplies and resume")
	p.select("Scatter")
	check(p.weapon=="Scatter" and p.loaded.Scatter==3,"equip looted weapon")
	var look=InputEventMouseMotion.new()
	look.relative=Vector2(42,-10)
	game.controls.handle(look,1280)
	await frames(15)
	check(p.yaw<-.09 and p.pitch>-.15,"camera look")
	game.controls.taps.fire=true
	await frames(3)
	check(p.loaded.Scatter==2 and game.profile.bag.Cones==11,"fire consumes one shell")
	game.controls.taps.reload=true
	await frames(128)
	check(p.loaded.Scatter==3,"timed reload")
	p.position=Oakwood.at(Vector2(-8,59.42))
	p.velocity=Vector3.ZERO
	p.yaw=0
	await frames(12)
	var floor_y=p.position.y
	Input.action_press("forward")
	Input.action_press("jump")
	await frames(48)
	check(not p.camera.is_position_behind(p.global_position) and p.camera.global_position.y>floor_y+3,"climbing camera stays with player")
	check(p.climbing and p.position.y>floor_y+3,"climb marked trunk")
	Input.action_release("forward")
	Input.action_release("jump")
	game.controls.taps.jump=true
	await frames(4)
	check(not p.climbing and p.velocity.y>0,"leap off trunk")
	p.position=Oakwood.at(Vector2(5.48,0))+Vector3.UP*.3
	p.velocity=Vector3.ZERO
	p.yaw=PI*.5
	await frames(34)
	Input.action_press("forward")
	Input.action_press("jump")
	await frames(76)
	Input.action_release("forward")
	Input.action_release("jump")
	check(p.position.y>=6 and p.position.x>5.1,"mantle onto Great Oak loot platform")
	p.yaw=0
	p.position=Oakwood.at(Vector2(0,67))+Vector3.UP*.2
	p.velocity=Vector3.ZERO
	p.pitch=-.18
	await frames(20)
	var ant=r.spawn("Ant",Oakwood.at(Vector2(0,62))+Vector3.UP*.25)
	await frames(118)
	check(ant.seen and ant.position.distance_to(p.position)<2.4 and p.hp<100,"AI detects, closes and bites")
	var count=game.profile.report.kills
	r.volley(p,p.position+Vector3.UP,ant.center(),Catalog.GUNS.Royal,0)
	await frames(6)
	check(game.profile.report.kills>count,"projectile kills and credits XP")
	for nearby in r.enemies:
		if not nearby.dead and nearby.position.distance_to(p.position)<14:
			r.damage(nearby,300,p.position,true)
	p.hp=47
	p.effects.Bleed=3.0
	check(p.heal("Dressing") and not p.heal("Dressing"),"no simultaneous healing")
	await frames(96)
	check(not p.effects.has("Bleed") and p.hp>65 and not game.profile.bag.has("Dressing"),"dressing consumes after delay and cures bleed")
	game.menus.change("Pack")
	await frames(2)
	game.back()
	p.position=r.forest.beacons[0].position+Vector3.BACK*1.9+Vector3.UP*.32
	p.velocity=Vector3.ZERO
	await frames(12)
	game.controls.taps.use=true
	await frames(2)
	check(r.clock.beacon==0 and is_instance_valid(r.bird),"call extraction bird")
	var called=r.clock.elapsed
	# A scripted defender clears threats, without changing the pickup clock.
	for i in 1796:
		if i%12==0:
			for foe in r.enemies:
				if foe.position.distance_to(p.position)<8 and not foe.dead:
					r.damage(foe,300,p.position,true)
		await physics_frame
	check(abs(r.clock.elapsed-called-1796.0/60)<.001,"thirty-second pickup uses simulation time")
	check(r.outcome=="","still defending before arrival")
	await frames(165)
	check(game.menus.state=="Results" and r.outcome=="Extracted","pickup animation and results")
	check(game.profile.data.stash.has("Scatter"),"loot returned to storage")
	game.return_home()
	game.menus.change("Extraction")
	game.menus.first.pressed.emit()
	check(game.raid!=null and game.menus.state=="","quick play from title")
	await frames(4)
	r=game.raid
	r.clock.elapsed=1439.99
	await frames(3)
	check(r.clock.phase()=="Dusk","scene transition to dusk")
	r.clock.elapsed=1499.99
	await frames(3)
	check(is_instance_valid(r.queen) and r.queen.hp>1000,"night boss spawn")
	var before_night=r.enemies.size()
	r.clock.elapsed=1620
	r.milestones(1619)
	check(r.enemies.size()<=before_night+3 and r.enemies.size()<=23,"night wave bounded")
	var before_refill=r.enemies.size()
	r.reinforce("",2,19)
	check(r.enemies.size()<=maxi(19,before_refill) and r.enemies.size()<=before_refill+2,"patrol refill bounded")
	for id in Catalog.GUNS:
		var w=Catalog.GUNS[id]
		game.profile.bag[id]=1
		game.profile.bag[w.ammo]=50
		r.player.sync()
		r.player.fill(id)
		r.player.select(id)
		r.player.shoot(false)
		check(r.player.weapon==id and game.profile.bag[w.ammo]==49 and r.bullets.size()>=w.pellets,"equip and fire "+id)
		await frames(2)
	r.damage(r.queen,2000,r.player.position,true)
	check(r.queen.dead and game.profile.data.stats.queens==1 and r.forest.caches.back().items.has("Royal jelly"),"queen credit and exclusive loot")
	game.profile.bag.merge({"Amber":1,"Rifle":1})
	game.profile.move_item(game.profile.bag,game.profile.secure,"Amber")
	r.player.hurt(500,Vector3.ZERO)
	await frames(110)
	check(game.menus.state=="Results" and game.profile.data.stash.has("Amber") and not game.profile.data.stash.has("Rifle"),"second raid death with secure loot")
	var old_raid=game.raid
	game.menus.replay()
	check(game.raid!=old_raid and game.raid.outcome=="" and game.raid.clock.elapsed==0,"replay after defeat starts a fresh match")
	await frames(3)
	game.raid.fast=true
	for i in 3605:
		if i%120==0: game.raid.player.hp=100
		await physics_frame
	check(game.raid.clock.elapsed==1800 and is_instance_valid(game.raid.queen),"accelerated run crosses all milestones")
	await frames(100)
	check(game.raid.outcome=="Left behind" and game.menus.state=="Results","third raid timeout")
