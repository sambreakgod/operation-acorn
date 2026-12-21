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
	var profile=Profile.new()
	game.profile=profile
	game.menus.profile=profile
	profile.path="user://packs-test.json"
	game.controls.mobile=true
	game.deploy()
	var r=game.raid
	var p=r.player
	for i in 24: await physics_frame
	check(profile.capacity(profile.bag)==28,"larger free bag")
	profile.bag.Battery=28
	r.forest.cache(p.position+Vector3.LEFT,{"Rifle":1},"Heavy crate",true)
	r.forest.cache(p.position+Vector3.RIGHT*3,{"Battery":30,"Pack":1},"Field salvage",true)
	var crate=r.forest.caches.back()
	for i in 4: await physics_frame
	check(profile.bag.has("Pack") and profile.capacity(profile.bag)==46,"upgrade full bag before nearer loot")
	check(profile.bag.Battery==45 and crate.items=={"Battery":13},"partial stack and exact leftovers")
	check(not profile.move_item(profile.bag,profile.secure,"Pack"),"cannot remove load-bearing pack")
	check(profile.capacity({"Pack":2})==46,"no duplicate bonuses")
	Catalog.add(profile.bag,"Battery",-1)
	for i in 3: await physics_frame
	check(profile.bag.Battery==45 and crate.items.Battery==12,"retry after freeing space")
	p.position+=Vector3.BACK*6
	for i in 20: await physics_frame
	game.menus.change("Pack")
	game.menus.drop_item("Battery")
	game.menus.change("")
	for i in 4: await physics_frame
	check(profile.bag.Battery==44 and r.prompt=="Recover dropped kit","discard stays on ground")
	game.controls.taps.use=true
	for i in 3: await physics_frame
	check(profile.bag.Battery==45,"manual reclaim")
	r.easy=false
	profile.bag.erase("Pack")
	profile.bag.Battery=28
	var flyer=r.spawn("Dragonfly",p.position+Vector3.UP*7+Vector3.LEFT)
	flyer.gear={"Pack":1}
	flyer.hurt(1000,p.position)
	var drop=r.forest.caches.back()
	for i in 3: await physics_frame
	check(drop.object.position.distance_to(p.position)<2 and r.near==drop and not profile.bag.has("Pack"),"flying loot lands in manual range")
	game.controls.taps.use=true
	for i in 3: await physics_frame
	check(profile.bag.has("Pack") and not r.forest.caches.has(drop),"manual pickup when full")
	check(profile.finish("Extracted",33),"extract")
	var saved=Profile.new()
	saved.path=profile.path
	check(saved.restore() and saved.data.stash.get("Pack")==1,"extracted pack persists")
	saved.data.kit={"Battery":29,"Pack":1}
	check(not saved.move_item(saved.data.kit,saved.data.stash,"Pack"),"keep load-bearing kit pack")
	print(passed," passed / ",errors," failed")
	quit(errors)
