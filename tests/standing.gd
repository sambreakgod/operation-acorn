extends SceneTree
class MockRoom:
	var snapshot
	var sent=[]
	var hits=[]
	var slot=0
	func read(): return JSON.stringify(snapshot)
	func seat(): return slot
	func terrain(value): assert(JSON.parse_string(value).size()>20)
	func scout(x,y,z,yaw,run,change,dodge): sent.append([x,y,z,yaw,run,change,dodge])
	func impact(id,power,snare): hits.append([id,power,snare])
	func pauseSolo(_value): pass
	func leave(): pass

func _initialize():
	if not "--test-profile" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.menus.change("Title")
	var room=MockRoom.new()
	var sq=game.squad
	sq.bridge=room
	var pad=game.controls
	var kit=game.profile.data.kit.duplicate()
	for slot in [0,1]:
		room.slot=slot
		room.sent.clear()
		var s={"step":1,"phase":"standing","bots":true,"duration":600,"elapsed":0,"left":7,"draw":false,"timer":600,"players":[],"boxes":[],"drops":[],"teams":[0,0,0,0,0,0,0],"zone":{"x":0,"z":0,"r":110}}
		for i in 14:
			if i==1 and slot==0: continue
			s.players.append({"id":i,"bot":i>=2,"x":-2*i,"z":69 if i<2 else 40,"yaw":0,"hp":100,"out":false,"team":int(i/2),"gun":"Rifle","bag":[],"kit":[],"shots":0,"run":false,"delay":0,"revive":0,"bleed":0})
		for i in 12: s.boxes.append({"x":20,"z":i*2,"taken":false})
		room.snapshot=s
		pad.mobile=slot==0
		sq.waiting=true
		await physics_frame
		for i in 32: await physics_frame
		var r=game.raid
		var p=r.player
		assert(r.enemies.size()==12 and p.camera.current and game.hud.visible and not room.sent.is_empty())
		var ammo=p.loaded[p.weapon]
		var old=p.position
		if pad.mobile:
			game.hud.layout.simple=true
			game.hud.prepare_touch()
			assert(pad.buttons.has_all(["aim","fire","map","jump","pause","bag","more"]))
			for row in [["down",1,pad.rest-Vector2(0,90)],["down",2,pad.buttons.aim],["down",3,pad.buttons.fire],["move",3,pad.buttons.fire+Vector2(60,15)]]:
				var xy=row[2]/game.hud.size
				game._input(pad.web_event([row[0],row[1],xy.x,xy.y],game.hud.size))
		else:
			for key in ["forward","aim","fire"]: Input.action_press(key)
			var event=InputEventMouseMotion.new()
			event.relative=Vector2(60,15)
			game._input(event)
		for i in 9: await physics_frame
		assert(absf(p.yaw)>.01 and p.aiming and p.loaded[p.weapon]<ammo and old.distance_to(p.position)>.05)
		for key in ["forward","aim","fire"]: Input.action_release(key)
		pad.reset()
		r.damage(r.enemies[0],20,p.position,true)
		assert(room.hits.back()==[2,20,false])
		for page in ["Map","Pack","Paused",""]:
			game.menus.change(page)
			await physics_frame
		s.players[slot].hp=0
		s.step+=1
		await physics_frame
		await physics_frame
		assert(not game.hud.visible)
		s.players[slot].hp=55
		s.step+=1
		await physics_frame
		await physics_frame
		assert(game.hud.visible)
		s.phase="lost"
		s.step+=1
		await physics_frame
		await physics_frame
		assert(sq.finished() and not game.hud.visible)
		sq.leave_match()
		await physics_frame
		assert(not game.raid and game.profile.data.kit==kit and game.menus.state=="Title")
		print("PASS standing controls seat ",slot)
	quit()
