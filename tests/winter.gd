extends SceneTree

func _initialize():
	if not "--test-profile" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	var p=game.profile
	p.path="user://winter-test.json"
	p.data=Profile.new().data
	var old=p.data.duplicate(true)
	old.erase("winter")
	old.erase("league")
	old.erase("wins")
	assert(p.validated(old) and old.winter.tracking==0)
	p.data.stash={"Cap":12,"Wild honey":4,"Scrap":8,"Fibre":5,"Pistol":1}
	for page in ["Treehouse","Trader jobs","Winter stores","Trophies","Workshop"]:
		game.menus.change(page)
		await process_frame
	for task in [["order",0],["feed",0],["build",5],["recycle","Pistol"],["track",1]]:
		Profile.Winter.pay(p,task[0],task[1])
	assert(p.data.winter.rep[0]==1 and p.data.stash.has("Tactical") and not p.data.stash.has("Pistol"))
	assert(p.restore() and Profile.Winter.bill(p.data,"Sight").Scrap==2)
	p.data.easy=false
	p.data.quick=true
	game.deploy()
	await physics_frame
	var r=game.raid
	assert(r.rescue and r.rivals.size()==8 and r.forest.beacons.size()==6)
	assert(r.rescue.available(r,0) and not r.rescue.available(r,5))
	r.clock.elapsed=530
	assert(not r.rescue.available(r,0) and r.rescue.available(r,5))
	r.player.position=r.forest.beacons[3].position
	r.contextual()
	r.interact()
	assert(r.clock.beacon==-1)
	p.bag.Battery=1
	r.contextual()
	r.interact()
	assert(r.clock.beacon==3 and r.clock.arrival==535 and not p.bag.has("Battery"))
	r.clock.elapsed=534.99
	await physics_frame
	await physics_frame
	assert(r.outcome=="Extracted" and p.data.winter.raids==1)
	print("PASS winter migration / projects / jobs / conditional extraction")
	quit()
