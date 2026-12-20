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
	game.profile.path="user://parkour-test.json"
	game.deploy()
	var r=game.raid
	for enemy in r.enemies: enemy.queue_free()
	r.enemies.clear()
	r.rivals.clear()
	var p=r.player
	for attempt in 2:
		p.position=Oakwood.at(Vector2(10,65))+Vector3.UP*.23
		p.velocity=Vector3.ZERO
		p.stamina=100
		p.yaw=0
		for j in 25: await physics_frame
		check(p.camera_arm>.9,"clear approach camera")
		var xp=game.profile.data.xp
		var discovered=r.explored.size()
		Input.action_press("forward")
		Input.action_press("sprint")
		var vaulted=false
		var reached=[]
		var next=57.45
		for frame in 440:
			await physics_frame
			if p.vault>0: vaulted=true
			if p.position.z<59.6:
				if attempt==0: Input.action_release("sprint")
				else: Input.action_press("jump")
			if attempt==0 and p.position.z<next and p.is_on_floor():
				game.controls.taps.jump=true
				print("Jump ",p.position)
				next=54.18 if next>56 else next-5
			if r.course.progress>0 and r.course.progress not in reached:
				reached.append(r.course.progress)
				print("Step ",r.course.progress," ",p.position)
			if p.position.z<40.4: break
		Input.action_release("sprint")
		Input.action_release("jump")
		Input.action_release("forward")
		for i in 10: await physics_frame
		print("Finish ",p.position," best ",r.course.best)
		check(vaulted,"sprint vault")
		check(reached==[1,2,3] and r.course.best>0,"course completion")
		check(game.profile.data.xp-xp-12*(r.explored.size()-discovered)==(25 if attempt==0 else 0),"XP once per raid")
	p.position=Oakwood.at(Vector2(-8,59.55))+Vector3.UP*1.6
	p.velocity=Vector3.ZERO
	p.yaw=0
	for j in 9: await physics_frame
	game.controls.taps.jump=true
	await physics_frame
	await physics_frame
	check(p.kick_time>0 and p.velocity.z>5 and p.velocity.y>5,"wall jump away from trunk")
	var energy=p.stamina
	game.controls.taps.jump=true
	await physics_frame
	await physics_frame
	check(p.stamina>=energy,"no second airborne kick")
	p.position=Oakwood.at(Vector2(10,62))+Vector3.UP*.2
	p.velocity=Vector3.ZERO
	for j in 40: await physics_frame
	p.effects.Web=3
	Input.action_press("forward")
	Input.action_press("sprint")
	for j in 60: await physics_frame
	check(p.vault==0 and p.position.z>60,"web prevents vault")
	Input.action_release("forward")
	Input.action_release("sprint")
	print(passed," passed / ",errors," failed")
	quit(errors)
