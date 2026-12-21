extends SceneTree
const Drift=preload("res://scripts/art/leaf_drift.gd")

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	var drift=Drift.new()
	var camera=Camera3D.new()
	root.add_child(camera)
	var base=Vector3(0,0,69)
	camera.position=base+Vector3(0,2,4)
	var sky={"strength":0.,"breeze":.32,"sheltered":false,"canopy":false,"storm":{"peak":0.}}
	var raid={"player":{"camera":camera,"position":base},"sky":sky,"clock":RaidClock.new(),
		"forest":{"autumn":false},"profile":{"data":{"options":{"Shake":1}}}}
	seed(183)
	var expected=randf()
	seed(183)
	drift.build(root)
	drift.detail(true)
	drift.tick(raid,0.)
	assert(drift.node.visible and drift.active==Drift.HIGH)
	assert(drift.batch.instance_count==Drift.HIGH and drift.batch.visible_instance_count==Drift.HIGH)
	var leaf=drift.pool[0]
	var before=leaf.at
	raid.player.position.x+=.4
	camera.position.x+=.4
	drift.tick(raid,0.)
	assert(leaf.at==before and drift.node.position==Vector3.ZERO)
	camera.global_position=before+Vector3.BACK*4.
	drift.tick(raid,0.)
	assert(Drift.sight_scale(camera.to_local(leaf.at))==0.)
	assert(Drift.sight_scale(Vector3(2,0,-6))==1.)
	assert(Drift.sight_scale(Vector3(1,0,0))==0.)
	camera.position=base+Vector3(0,2,4)
	leaf.at=base+Vector3.UP*5.
	leaf.floor_y=0.
	before=leaf.at
	var start_spin=leaf.spin
	sky.strength=1.
	sky.storm.peak=1.
	for i in 60: drift.tick(raid,1./60.)
	assert(leaf.at.y<before.y-1. and leaf.at.x>before.x+2.)
	assert(leaf.spin!=start_spin and randf()==expected)
	var green=drift.palette[0]
	raid.forest.autumn=true
	raid.clock.elapsed=1660
	sky.strength=0.
	drift.tick(raid,0.)
	assert(drift.palette[0]!=green and drift.material.albedo_color.r<.7)
	drift.detail(false)
	drift.tick(raid,0.)
	assert(drift.batch.visible_instance_count==Drift.LOW)
	raid.profile.data.options.Shake=0
	drift.tick(raid,0.)
	assert(drift.active>0 and drift.active<Drift.LOW)
	sky.sheltered=true
	drift.tick(raid,0.)
	assert(not drift.node.visible)
	sky.canopy=true
	drift.tick(raid,0.)
	assert(drift.node.visible)
	for y in [-5.,-20.,54.,23.]:
		raid.player.position.y=y
		drift.tick(raid,.016)
		assert(drift.node.visible==(y==23.))
	var count=get_node_count()
	for i in 600:
		raid.player.position=Vector3(i*.12,1,2)
		drift.tick(raid,1./60.)
	assert(drift.batch.instance_count==Drift.HIGH and get_node_count()==count)
	assert(drift.pool[0]==leaf and leaf.at.distance_to(raid.player.position)<=18.2)
	print("PASS leaf anchoring, aiming lane, weather, seasons, shelters, motion settings and pooling")
	quit()
