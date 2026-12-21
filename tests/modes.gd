extends SceneTree
class MockRoom:
	var snapshot
	var sent=[]
	var hits=[]
	var orders=[]
	var slot=0
	func read(): return JSON.stringify(snapshot)
	func seat(): return slot
	func terrain(value): assert(JSON.parse_string(value).size()>2)
	func scout(x,y,z,yaw,run,change,dodge): sent.append([x,y,z,yaw,run,change,dodge])
	func impact(id,power,snare,_head=false): hits.append([id,power,snare])
	func pauseSolo(_value): pass
	func command(op,n=0,_b=0): orders.append([op,n])
	func selected(): return "[]"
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
	for kind in ["solo","raid","duo","versus","hard","coop"]:
		var s=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("OAK_TEST_DIR")+"/"+kind+".json"))
		room.snapshot=s
		sq.waiting=true
		for n in 4: await physics_frame
		var r=game.raid
		assert(r.field and r.evacuation==s.raid)
		assert(r.forest.autumn==(not s.raid))
		assert((r.forest.bark.get_shader_parameter("autumn")==true)==r.forest.autumn)
		assert(r.world.targets.size()==16)
		assert(r.riding==(not s.raid))
		if r.riding:
			# All riders share the same seat until their individual drop.
			# Hold the host still for a few frames, as on a slow web client.
			for p in s.players:
				p.x=54
				p.y=34
				p.z=46
			s.step+=1
			for frame in 5: await physics_frame
			room.orders.clear()
			var touch=InputEventScreenTouch.new()
			touch.pressed=true
			touch.position=r.drop_map.board(sq.size).get_center()
			game.raid_input(touch)
			assert(room.orders==[["markDrop",160]])
			var click=InputEventMouseButton.new()
			click.pressed=true
			click.button_index=MOUSE_BUTTON_LEFT
			click.position=r.drop_map.jump_button(sq.size).get_center()
			game.raid_input(click)
			assert(room.orders.back()[0]=="drop" and pad.fingers.is_empty())
			# One rival jumps with us while the rest stay on the eagle.
			s.players.back().airborne=false
			s.players[0].airborne=false
			s.players[0].y=34
			s.step+=1
			for frame in 5: await physics_frame
			assert(not r.riding and r.release_time>0 and r.player.gliding)
			assert(r.drop_bird.position.y>r.player.position.y+3)
			for frame in 72: await physics_frame
			assert(not is_instance_valid(r.drop_bird) and r.player.gliding and r.player.position.y<30)
			assert(r.visible and r.player.collision_mask==1)
			assert(r.units[int(s.players.back().id)].collision_layer==2)
			if kind=="solo":
				for frame in 600:
					await physics_frame
					if not r.landing: break
				assert(not r.landing and r.player.collision_mask==3)
		if not s.raid:
			var index=s.boxes.size()-1
			var box=sq.state.boxes[index]
			r.player.position=sq.pos(box)
			r.contextual()
			assert(r.case_near==index and not r.auto_pickup() and r.prompt.contains("Open gun box"))
			room.orders.clear()
			pad.mobile=true
			game.hud.prepare_touch()
			assert(pad.buttons.has("use"))
			var tap=InputEventScreenTouch.new()
			tap.pressed=true
			tap.position=pad.buttons.use
			game.raid_input(tap)
			assert(pad.sample(.016).has("use"))
			pad.reset()
			pad.mobile=false
			var key=InputEventKey.new()
			key.pressed=true
			key.physical_keycode=KEY_E
			key.keycode=KEY_E
			game.raid_input(key)
			assert(pad.sample(.016).has("use"))
			r.interact()
			assert(room.orders==[["openGun",index]])
			box.taken=true
			r.contextual()
			assert(r.case_near!=index)
		s.broken=[5,12,14]
		s.cones=[{"id":14,"x":-34,"z":-22,"y":0}]
		s.players[0].airborne=false
		s.players[0].bag=[7,4]
		s.players[0].y=2
		s.players[0].hp=90
		s.players[0].x=1
		s.players[0].z=63
		s.step+=1
		for n in 6: await physics_frame
		assert(r.world.rolling.has(14))
		if kind=="hard":
			r.player.position=r.world.cart.position
			r.interact()
			assert(not r.world.ride(r,.016,{})) # Recent damage dismounts the rider.
			r.player.pain=0
			r.interact()
			assert(r.world.ride(r,.016,{}))
			assert(not r.world.ride(r,.016,{"jump":true}))
		assert(r.vines.loops[0].cut and not r.vines.loops[0].rope.visible and not is_instance_valid(r.world.targets[12]))
		assert(r.profile.bag.has("Rifle") and r.profile.bag.has("Vest"))
		game.menus.change("Map")
		await process_frame
		game.menus.change("")
		if kind=="duo":
			s.players[0].out=true
			s.players[0].hp=0
			s.step+=1
			for n in 3: await physics_frame
			assert(not sq.finished() and not sq.banked)
		if s.raid:
			assert(r.insects.size()==5)
			var fallen=s.players.back()
			fallen.hp=0
			fallen.bleed=300
			s.bugs.pop_back()
			s.step+=1
			for n in 3: await physics_frame
			assert(r.insects.size()==4 and r.units[int(fallen.id)].collision_layer==2)
		s.players[0].place=1
		s.players[0].boarded=s.raid
		s.phase="won"
		s.step+=1
		for n in 3: await physics_frame
		assert(sq.banked)
		var xp=game.profile.data.xp
		s.step+=1
		await physics_frame
		assert(game.profile.data.xp==xp)
		sq.leave_match()
		await process_frame
		print("PASS ",kind)
	quit()
