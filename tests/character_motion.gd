extends SceneTree

# Drive the real capsule and camera on a clear platform above the canopy.
const DT=1./60.
const FLOOR=Vector3(0,80,0)
var game
var scout
var model
var failures=0

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func step(cmd={}):
	var input=game.controls.sample(DT)
	input.merge(cmd,true)
	scout.tick(DT,input)

func run():
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://character-motion.json"
	game.profile.data.kit={"Pistol":1,"Seeds":40}
	game.profile.data.auto_sprint=false
	game.deploy()
	game.set_physics_process(false)
	scout=game.raid.player
	model=scout.model
	game.raid.forest.solid(FLOOR-Vector3.UP*.1,Vector3(30,.2,30))
	game.raid.forest.solid(FLOOR+Vector3(9,2,0),Vector3(3,4,2))
	await physics_frame
	scout.position=FLOOR+Vector3.UP*.1
	check(scout.weapon=="Pistol" and scout.swap_weapon=="Sling","a fresh loadout has a different quick swap weapon")
	for i in 30: step()
	stride_and_jump()
	reload_and_swap()
	side_roll()
	climb()
	game.queue_free()
	await process_frame
	if failures==0: print("PASS scout stride, jump, landing, reload, swap, roll and climb")
	quit(failures)

func stride_and_jump():
	var raised=[false,false]
	var planted=[0,0]
	for i in 48:
		var last=[model.feet[0].global_position,model.feet[1].global_position]
		step({"move":Vector2.UP,"sprint_held":true})
		var gap=model.feet[0].global_position.y-model.feet[1].global_position.y
		if gap>.055: raised[0]=true
		if gap<-.055: raised[1]=true
		# At speed the capsule covers 14 cm per tick. A planted ankle
		# should remain in the same place in world space while it passes.
		if i>=24:
			for j in 2:
				if model.feet[j].global_position.distance_to(last[j])<.012: planted[j]+=1
	check(planted[0]>=3 and planted[1]>=3,"both paws plant without sliding at full speed")
	check(raised[0] and raised[1] and model.action=="sprint" and model.travel.z< -6,"alternating forward strides")
	for i in 30: step()
	check(scout.is_on_floor() and model.travel.length()<.1,"feet stop when the scout stops")
	for foot in model.feet:
		var ground=(foot.global_transform*foot.get_aabb()).position.y
		check(absf(ground-FLOOR.y)<.025,"resting paws planted on the platform")
	step({"jump":true})
	check(model.action=="air" and model.travel.y>6,"jump follows takeoff")
	for i in 10: step()
	var rising=model.feet[0].transform
	for i in 28: step()
	check(model.action=="air" and model.travel.y< -3 and not rising.is_equal_approx(model.feet[0].transform),"falling pose follows vertical speed")
	for i in 16:
		step()
		if scout.is_on_floor(): break
	check(model.action=="land" and scout.land>0,"ground contact drives landing")
	for i in 22: step()
	check(model.action=="idle" and absf(scout.position.y-FLOOR.y)<.01,"recovery on the same floor")

func reload_and_swap():
	var muzzle=scout.muzzle_position()
	var barrel=model.body.global_transform.affine_inverse()*model.gun.global_transform
	scout.loaded.Pistol=0
	step({"reload":true})
	var frames=ceili(scout.action_duration/DT)
	var prop=model.paws.cartridge
	var halfway=floori(frames*.5)
	for i in halfway: step()
	var reloading=model.body.global_transform.affine_inverse()*model.gun.global_transform
	check(model.action=="reload" and absf(model.progress-.5)<.03 and not barrel.is_equal_approx(reloading),"reload moves the gun on the action clock")
	check(prop.visible and scout.loaded.Pistol==0 and scout.muzzle_position().is_equal_approx(muzzle),"visible round preserves aim and magazine timing")
	for i in frames-halfway+1: step()
	check(not prop.visible and model.action!="reload" and scout.loaded.Pistol==Catalog.GUNS.Pistol.mag,"magazine fills at completion")
	scout.loaded.Pistol=0
	step({"reload":true})
	for i in floori(frames/3.): step()
	step({"swap":true})
	check(not prop.visible and model.action!="reload" and model.current=="Sling" and scout.loaded.Pistol==0,"swapping cancels the old reload")

func side_roll():
	var view=scout.camera.global_basis
	var height=scout.shape.shape.height
	scout.position=FLOOR+Vector3.UP*5
	scout.velocity=Vector3.ZERO
	for i in 30: step()
	for i in 18:
		step({"move":Vector2.RIGHT})
		if scout.parkour.roll>0: break
	var elapsed=0
	var bank=0.
	var inverted=false
	var steady=true
	while scout.parkour.roll>0 and elapsed<30:
		if model.phase<.4: bank=maxf(bank,model.pivot.global_basis.y.x)
		inverted=inverted or model.pivot.global_basis.y.y<-.8
		steady=steady and model.action=="roll" and model.phase>=0 and model.phase<=1 and scout.camera.global_basis.is_equal_approx(view) and scout.shape.shape.height==height
		step()
		elapsed+=1
	check(steady and inverted and bank>.5,"rightward roll rotates the rig while camera and capsule stay upright")
	check(elapsed==ceili(.38/DT) and scout.position.x>2,"roll timing and travel")
	for i in 24: step()
	check(model.action=="idle" and model.pivot.global_basis.y.dot(Vector3.UP)>.995,"roll unwinds fully")

func climb():
	scout.position=FLOOR+Vector3(9,.1,1.71)
	scout.velocity=Vector3.ZERO
	for i in 18: step()
	var reach=[]
	for i in 22:
		step({"move":Vector2.UP,"jump_held":true})
		if i>=5: reach.append(model.paws.hands[0].global_position.y-model.paws.hands[1].global_position.y)
	check(reach.max()-reach.min()>.25,"paws reach independently of the torso")
	check(model.action=="climb" and model.travel.y>2 and not model.gun.visible,"climbing frees both paws")
	var anchor=scout.position
	for i in 14: step()
	check(model.action=="climb" and scout.position.distance_to(anchor)<.05,"hang holds position")
	var pull=0.
	for i in 75:
		step({"move":Vector2.UP})
		if model.action=="pull": pull=maxf(pull,model.phase)
		if scout.is_on_floor() and scout.position.y>=FLOOR.y+4: break
	for i in 22: step()
	check(pull>.5 and scout.is_on_floor() and scout.position.y>=FLOOR.y+4 and model.gun.visible,"pull over lip and return to armed stance")
