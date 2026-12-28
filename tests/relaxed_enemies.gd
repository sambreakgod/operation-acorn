extends SceneTree

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

# Replay the same shot to compare dispersion independently of random aim.
func shot_error(u):
	u.cooldown=0
	var before=u.raid.bullets.size()
	seed(821)
	u.tactics.shoot(u)
	assert(u.raid.bullets.size()==before+1)
	var shot=u.raid.bullets.back()
	return shot.v.angle_to(u.target.position+Vector3.UP*.68-shot.start)

func run():
	seed(921)
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://relaxed-enemies-test.json"
	game.profile.data.easy=true
	game.deploy()
	game.set_physics_process(false)
	var raid=game.raid
	var p=raid.player
	raid.relaxed=true
	# Keep sight lines above the forest and away from existing patrols.
	var base=Vector3(0,88,0)
	var u=raid.spawn("Rival",base)
	u.aggression=1
	u.weapon="Rifle"
	u.gear={"Seeds":12}
	var ai=u.tactics
	ai.magazine=12
	p.position=base+Vector3.FORWARD*16
	await physics_frame
	u.choose_target()
	assert(not u.seen)
	raid.clock.elapsed=21
	p.position=base+Vector3.FORWARD*21
	u.choose_target()
	assert(not u.seen)
	p.position=base+Vector3.FORWARD*16
	u.choose_target()
	assert(u.target==p)
	ai.tick(u,.4)
	u.choose_target()
	ai.shoot(u)
	assert(ai.magazine==12)
	ai.tick(u,.3)
	var assisted=shot_error(u)
	raid.relaxed=false
	assert(assisted>shot_error(u))

	# A new contact must not delay a shot at another rival or spoil its aim.
	raid.relaxed=true
	raid.clock.elapsed=0
	var other=raid.spawn("Rival",base+Vector3.RIGHT*20)
	p.position=base+Vector3.BACK*40
	u.memory=0
	u.choose_target()
	assert(u.target==other and ai.reaction<=0)
	p.position=base+Vector3.FORWARD*8
	u.choose_target()
	assert(u.target==p and ai.reaction>.5)
	other.position=base+Vector3.RIGHT*3
	u.choose_target()
	assert(u.target==other and ai.reaction<=0)
	var normal=shot_error(u)
	raid.relaxed=false
	assert(is_equal_approx(normal,shot_error(u)))

	# Standard has role-specific reaction times for other targets.
	raid.easy=false
	raid.rescue=preload("res://scripts/game/rescue.gd").new()
	raid.relaxed=true
	ai.role="Hunter"
	other.position=base+Vector3.RIGHT*20
	u.choose_target()
	assert(u.target==p and ai.reaction>.5)
	other.position=base+Vector3.RIGHT*3
	u.choose_target()
	assert(u.target==other and is_equal_approx(ai.reaction,.2))
	other.position=base+Vector3.RIGHT*20
	raid.relaxed=false
	u.choose_target()
	assert(u.target==p and is_equal_approx(ai.reaction,.2))

	# Insects still react to noise and damage at their normal search range.
	var ant=raid.spawn("Ant",base+Vector3.RIGHT*40)
	ant.aggression=1
	p.position=ant.position+Vector3.FORWARD*10
	raid.relaxed=true
	ant.choose_target()
	assert(not ant.seen)
	ant.investigate(p.position)
	ant.choose_target()
	assert(ant.target==p)
	ant.memory=0
	raid.relaxed=false
	ant.choose_target()
	assert(ant.target==p)
	print("PASS relaxed opening sight, reaction, rival spread, bot fights and alert insects")
	game.queue_free()
	await process_frame
	quit()
