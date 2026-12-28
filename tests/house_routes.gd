extends SceneTree

const Homes=preload("res://scripts/world/hamlets.gd")
var errors=0

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		errors+=1

func host_blocked(walls,pos):
	for wall in walls:
		var d=pos-Vector2(wall[0],wall[1])
		if wall[3]>0:
			if absf(d.x)<wall[2] and absf(d.y)<wall[3]: return true
		elif d.length()<wall[2]: return true
	return false

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://house-routes.json"
	game.deploy()
	game.set_physics_process(false)
	var r=game.raid
	for unit in r.enemies: unit.queue_free()
	r.enemies.clear()
	r.rivals.clear()
	await physics_frame
	game.squad.forest=r.forest
	var walls=game.squad.collision_map()
	for den in Oakwood.DENS.values():
		for offset in Homes.LODGES:
			var center=den+offset
			var p=Oakwood.at(center)
			for step in range(-8,9):
				check(not host_blocked(walls,center+Vector2(0,.5*step)),"clear host route at "+str(center))
			check(not host_blocked(walls,center+Vector2.RIGHT),"host loot spot at "+str(center))
			# Test the real scene including the interior cache and the sloping ground.
			for s in [-1,1]:
				var sill=Oakwood.at(center+Vector2(2.71*s,0))
				check(host_blocked(walls,Oakwood.flat(sill)),"host sidewall at "+str(sill))
				var direction=Vector3.RIGHT*s
				var low=sill+Vector3.UP*.54
				var high=sill+Vector3.UP*1.4
				check(r.blocked(low-direction,low+direction),"solid cover below window at "+str(sill))
				check(not r.blocked(high-direction,high+direction),"open sightline through window at "+str(sill))
				cross_room(game,p,s)
			check(r.blocked(p+Vector3.UP*2,p+Vector3.UP*6),"solid ceiling at "+str(center))
	if errors==0: print("PASS four lodges, eight walk-throughs, loot, windows, overhead cover and host collision map")
	quit(errors)

func cross_room(game,p,side):
	var r=game.raid
	var scout=r.player
	scout.position=Oakwood.at(Oakwood.flat(p)+Vector2(0,4*side))+Vector3.UP*.12
	scout.reset_traversal()
	scout.yaw=0 if side==1 else PI
	scout.pitch=0
	scout.view(0)
	var c=game.controls.sample(1./60)
	c.move=Vector2.UP
	c.simple_touch=true
	var inside=false
	for frame in 130:
		scout.tick(1./60,c)
		if not inside and absf(scout.position.z-p.z)<.3:
			inside=true
			r.contextual()
			check(r.near and r.near.object.position.is_equal_approx(Oakwood.at(Oakwood.flat(p)+Vector2.RIGHT)),"interior loot reachable at "+str(p))
			check(scout.is_on_floor() and not scout.low and not scout.climbing,"walk upright at "+str(p))
			var eye=scout.position+Vector3.UP*1.3
			check(not r.blocked(eye,scout.camera.global_position),"camera stays clear at "+str(p))
		if (scout.position.z-p.z)*side< -3.6: break
	check(inside and (scout.position.z-p.z)*side< -3.6,"both doorways at "+str(p)+" from side "+str(side))
