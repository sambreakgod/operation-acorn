extends SceneTree

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	seed(931)
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://solo-rivals-test.json"
	game.profile.data.easy=false
	game.deploy()
	game.set_physics_process(false)
	var raid=game.raid
	var p=raid.player
	# An isolated shelf keeps the sight lines independent of forest generation.
	var base=Vector3(0,88,0)
	raid.forest.solid(base-Vector3.UP*.1,Vector3(36,.2,36),false)
	var u=raid.spawn("Rival",base)
	var ai=u.tactics
	ai.role="Hunter"
	u.aggression=1
	u.weapon="Rifle"
	u.gear={"Seeds":12,"Bandage":1}
	ai.magazine=12
	p.position=base+Vector3.FORWARD*10
	await physics_frame
	u.choose_target()
	assert(u.target==p and ai.reaction>0)
	ai.shoot(u)
	assert(ai.magazine==12)
	ai.tick(u,.35)
	ai.shoot(u)
	assert(ai.magazine==11)
	# Newly hidden between perception ticks. An old aim must not fire.
	raid.stealth.quiet=true
	raid.stealth.hidden=true
	u.cooldown=0
	ai.shoot(u)
	assert(ai.magazine==11)
	raid.stealth.quiet=false
	raid.stealth.hidden=false
	var remembered=p.position
	var wall=raid.forest.solid(base+Vector3(0,1.5,-5),Vector3(3,3,.6),false)
	await physics_frame
	p.position.x=2
	u.choose_target()
	assert(not u.seen and u.target==null and u.goal==remembered)
	assert(ai.search_point!=null and absf(ai.search_point.x)>3)
	assert(absf(ai.search_point.y-base.y)<.1)
	assert(not raid.blocked(u.center(),ai.search_point+Vector3.UP))
	var peek=ai.search_point
	p.position.x=-2
	u.choose_target()
	assert(u.goal==remembered and ai.search_point==peek)
	# A new sound is a position, never a lock on a hidden actor.
	var noise=base+Vector3(8,0,-3)
	raid.noise(noise,15)
	u.choose_target()
	assert(u.goal==noise and u.target==null and ai.search_point==null)
	u.memory=0
	u.choose_target()
	assert(not u.seen and u.goal!=p.position and u.goal!=noise and ai.search_point==null)
	ai.role="Skittish"
	u.choose_target()
	assert(u.retreat<=0)
	wall.queue_free()
	await physics_frame
	u.choose_target()
	assert(u.target==p and u.retreat>0)
	u.retreat=0
	ai.role="Hunter"
	u.weapon="Scatter"
	u.gear={"Cones":12}
	u.think=.2
	u.tick(1./60)
	assert(u.velocity.z< -3)
	u.weapon="Rifle"
	u.gear={"Seeds":12}
	p.position=base+Vector3.FORWARD*5
	u.choose_target()
	ai.next_flank=1
	u.tick(1./60)
	assert(u.velocity.z>1)
	# Another squirrel is a valid rival in solo, never a teammate.
	var third=raid.spawn("Rival",base+Vector3.RIGHT*2)
	u.choose_target()
	assert(u.target==third)
	# A big impact prompts a cover check on the next decision, even
	# before low health or an empty magazine would force a retreat.
	third.position=base+Vector3.FORWARD*10
	p.position=base+Vector3.BACK*15
	u.position=base
	u.strafe=1
	u.gear={"Seeds":12}
	raid.forest.solid(base+Vector3(2.2,1.25,-3),Vector3(2,2.5,.6))
	await physics_frame
	u.choose_target()
	u.hurt(25,third.position)
	ai.defend(u)
	assert(u.hp>39 and u.shelter>0 and u.cover.x>2)
	print("PASS solo sight, concealment, bounded searches, loud distractions, weapon spacing and independent rivals")
	game.queue_free()
	await process_frame
	quit()
