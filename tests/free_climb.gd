extends SceneTree

var game
var raid
var player
var passed=0
var errors=0

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(ok,line):
	print("PASS " if ok else "FAIL ",line," ",player.position)
	if ok: passed+=1
	else: errors+=1

func place(pos,yaw):
	Input.action_release("forward")
	Input.action_release("jump")
	Input.action_release("right")
	player.grip.stop(player)
	player.brace=0
	player.position=pos
	player.yaw=yaw
	player.velocity=Vector3.ZERO
	player.stamina=100
	for i in 18: await physics_frame

func climb(label,pos,yaw,top,frames=110):
	await place(pos,yaw)
	Input.action_press("forward")
	Input.action_press("jump")
	var landed=false
	var grip=false
	for i in frames:
		await physics_frame
		grip=grip or player.climbing
		if player.position.y>top-.12 and player.is_on_floor():
			landed=true
			break
	check(landed and grip,label)
	Input.action_release("forward")
	Input.action_release("jump")

func run():
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://free-climb.json"
	game.profile.data.easy=false # Keep the unopened crate in place during setup.
	game.deploy()
	raid=game.raid
	player=raid.player
	for enemy in raid.enemies: enemy.queue_free()
	raid.enemies.clear()
	raid.rivals.clear()
	var world=raid.forest
	print("High paths ",world.high_paths.size())
	var route=world.high_paths[1]
	var tree=Oakwood.at(route[3])
	var inward=(tree-route[0]).slide(Vector3.UP).normalized()
	var foot=route[0]+inward*.46
	foot.y=Oakwood.height(foot.x,foot.z)+.4
	await climb("climb from ground to fork",foot,atan2(-inward.x,-inward.z),route[0].y+.54,160)
	for target in [route[1],route[2]]:
		var delta=(target-player.position).slide(Vector3.UP)
		player.yaw=atan2(-delta.x,-delta.z)
		Input.action_press("forward")
		for i in 130:
			await physics_frame
			if (player.position-target).slide(Vector3.UP).length()<.32: break
		Input.action_release("forward")
		check(player.is_on_floor() and player.position.distance_to(target)<.89,"walk to next fork")
	var board=Oakwood.at(Vector2(-38,25))
	await climb("outpost barricade",board+Vector3(1.48,.55,.96),0,board.y+1.9)
	var crate=Oakwood.at(Vector2(.85,63))
	await climb("supply crate",crate+Vector3(0,.5,1.12),0,crate.y+.78)
	var base=Oakwood.at(Vector2(48,-22))
	var cap=raid.ray(base+Vector3(.62,7,0),base+Vector3(.62,1,0))
	await climb("tilted battery",base+Vector3(.35,.52,1.65),0,cap.position.y,160)
	await climb("log shell",Oakwood.at(Vector2(15.52,34))+Vector3.UP*.5,PI/2,Oakwood.height(12,34)+3.85)
	var site=Oakwood.at(Vector2(-76,75))
	await climb("tent roof",site+Vector3(3,1.24,3.29),0,site.y+2.62)
	# A previously unknown ledge, with the camera turned away mid-climb.
	var base2=Vector3(0,10,73)
	world.solid(base2-Vector3.UP*.15,Vector3(10,.3,10))
	world.solid(base2+Vector3.UP*2,Vector3(3,4,2))
	await place(base2+Vector3(0,.1,1.71),0)
	Input.action_press("forward")
	Input.action_press("jump")
	for i in 16: await physics_frame
	check(player.climbing,"unmarked wall grab")
	Input.action_release("forward")
	Input.action_release("jump")
	var held=player.position.y
	for i in 14: await physics_frame
	check(player.climbing and abs(player.position.y-held)<.05,"hang with both controls released")
	player.yaw=PI*.73
	Input.action_release("forward")
	Input.action_press("right")
	for i in 12: await physics_frame
	check(player.climbing and player.position.x>.35,"shimmy with free camera")
	Input.action_release("right")
	Input.action_press("forward")
	for i in 70:
		await physics_frame
		if player.position.y>=14 and player.is_on_floor(): break
	check(player.position.y>=14 and player.is_on_floor(),"pull onto unknown ledge")
	# An overhead slab cannot be crossed by the player capsule.
	world.solid(base2+Vector3.UP*3.2,Vector3(8,.4,8))
	await place(base2+Vector3(0,.1,1.7),0)
	Input.action_press("forward")
	Input.action_press("jump")
	for i in 62: await physics_frame
	check(player.position.y<11.4,"ceiling blocks climb")
	Input.action_press("crouch")
	for i in 4: await physics_frame
	check(not player.climbing,"drop from hold")
	Input.action_release("crouch")
	await place(Oakwood.at(Vector2(0,Oakwood.LIMIT+.03))+Vector3.UP*.34,PI)
	Input.action_press("forward")
	Input.action_press("jump")
	for i in 36: await physics_frame
	check(not player.climbing and player.position.z<Oakwood.LIMIT+.5,"perimeter remains closed")
	Input.action_release("forward")
	Input.action_release("jump")
	print(passed," passed / ",errors," failed")
	quit(errors)
