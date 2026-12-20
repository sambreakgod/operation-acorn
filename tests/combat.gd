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
	game.profile.path="user://combat-test.json"
	game.deploy()
	var r=game.raid
	for enemy in r.enemies: enemy.queue_free()
	r.enemies.clear()
	r.rivals.clear()
	var p=r.player
	var base=Vector3(0,11,80)
	r.forest.solid(base-Vector3.UP*.1,Vector3(20,.2,34))
	p.position=base+Vector3.UP*.1
	p.velocity=Vector3.ZERO
	await frames(20)
	Input.action_press("forward")
	game.controls.taps.dodge=true
	await frames(7)
	check(p.dodge>0 and p.low and p.shape.shape.height<1.3 and p.position.y>11.1,"dive changes hitbox and lifts off")
	await frames(25)
	Input.action_press("sprint")
	Input.action_press("crouch")
	await frames(7)
	check(p.slide_time>0 and p.velocity.z< -8 and p.low,"combat slide")
	for key in ["sprint","forward","crouch"]: Input.action_release(key)
	await frames(45)
	p.position=base+Vector3.UP*.1
	p.velocity=Vector3.ZERO
	var wall=r.forest.solid(base+Vector3(0,.55,-1),Vector3(6,1.1,.38))
	Input.action_press("crouch")
	await frames(19)
	check(p.low and not p.peeking,"duck behind wall")
	Input.action_press("aim")
	await frames(14)
	check(p.peeking and not p.low,"aim exposes head")
	game.controls.taps.fire=true
	await frames(3)
	check(r.bullets.size()==1 and r.bullets[0].node.position.z<79 and p.bloom>0,"bullet clears cover")
	Input.action_release("aim")
	await frames(43)
	check(p.low and p.bloom==0,"duck and recover")
	Input.action_release("crouch")
	var foe=r.spawn("Stag",base+Vector3(0,.01,-2))
	var health=foe.hp
	r.gear.detonate(r,base+Vector3(0,.18,0))
	check(foe.hp==health and p.hp<100,"cover shields enemy and grenade hurts thrower")
	wall.queue_free()
	foe.queue_free()
	r.enemies.clear()
	game.controls.taps.trap=true
	await frames(40)
	check(r.gear.traps==0 and r.gear.active.size()==1,"arm trap")
	foe=r.spawn("Stag",p.position+Vector3.RIGHT*.98)
	foe.charge=.5
	await frames(4)
	check(foe.snared>3 and foe.charge<=0 and foe.hp<health and r.gear.active.is_empty(),"snare interrupts charge once")
	foe.queue_free()
	r.enemies.clear()
	game.controls.taps.grenade=true
	await frames(6)
	check(r.gear.grenades==1 and r.gear.active.size()==1 and r.gear.active[0].node.position.z<79,"throw forward")
	await frames(100)
	check(r.gear.active.is_empty(),"fuse expires")
	var controls=game.controls
	var layout=game.hud.layout
	layout.arrange(Vector2(1280,720),Vector2(32,8))
	controls.buttons=layout.positions.duplicate()
	controls.buttons.erase("stick")
	controls.radii=layout.radii
	for id in ["grenade","trap","dodge"]:
		var event=InputEventScreenTouch.new()
		event.position=controls.buttons[id]
		event.pressed=true
		controls.handle(event,1280)
		check(controls.sample(.016).has(id),"touch "+id)
		event.pressed=false
		controls.handle(event,1280)
	print(passed," passed / ",errors," failed")
	quit(errors)

func frames(n):
	for i in n: await physics_frame
