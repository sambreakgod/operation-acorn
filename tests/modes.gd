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
	func scout(x,y,z,yaw,run,change,dodge,_motion=0): sent.append([x,y,z,yaw,run,change,dodge])
	func impact(id,power,snare,_head=false): hits.append([id,power,snare,_head])
	func pauseSolo(_value): pass
	func command(op,n=0,_b=0): orders.append([op,n])
	func selected(): return "[]"
	func leave(): pass

func _initialize():
	if not "--test-profile" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check_dive_heading(r):
	# Keep the movement thumb down while the other thumb double-taps.
	# A flat platform isolates the steering from branches and uneven ground.
	var pad=Controls.new()
	pad.mobile=true
	pad.relaxed=r.relaxed
	var canvas=Vector2(1280,720)
	var dt=1.0/60
	var p=r.player
	r.forest.solid(Vector3(0,79.9,0),Vector3(64,.2,64),false)
	await physics_frame
	for stick in [Vector2.RIGHT,Vector2(1,-1).normalized(),Vector2.UP]:
		pad.reset()
		p.reset_traversal()
		p.position=Vector3(0,80.04,0)
		p.yaw=0
		p.stamina=p.traits[3]
		for i in 10: p.tick(dt,pad.sample(dt))
		var end=Vector2(.15,.6)+stick*120/canvas
		pad.handle(pad.web_event(["down",0,.15,.6],canvas),canvas.x)
		pad.handle(pad.web_event(["move",0,end.x,end.y],canvas),canvas.x)
		for i in 48: p.tick(dt,pad.sample(dt))
		var heading=p.yaw
		var expected=Vector3(stick.x,0,stick.y)
		if p.velocity.slide(Vector3.UP).normalized().dot(expected)<=.999: return false
		for tap in 2:
			pad.handle(pad.web_event(["down",1,.7,.5],canvas),canvas.x)
			pad.handle(pad.web_event(["up",1,.7,.5],canvas),canvas.x)
			p.tick(dt,pad.sample(dt))
		if p.dodge<=0: return false
		for i in 72:
			p.tick(dt,pad.sample(dt))
			if absf(angle_difference(heading,p.yaw))>=.01: return false
		if p.dodge>0 or not p.is_on_floor(): return false
		if p.velocity.slide(Vector3.UP).normalized().dot(expected)<=.999: return false
	print("PASS held right, diagonal and forward through dive recovery")
	return true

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
		# Even an unexpected flag on a shared match cannot turn on assistance.
		s.guided=true
		room.snapshot=s
		sq.waiting=true
		for n in 4: await physics_frame
		var r=game.raid
		assert(r.relaxed==(kind=="solo"))
		assert(game.controls.relaxed==(game.controls.mobile and kind=="solo"))
		assert(r.player.recovery_limit()==0)
		# Both local field modes share the same temporary detail controller.
		game.adaptive=true
		var options=r.profile.data.options.duplicate()
		game.pacing.economy=2
		game.apply_render_budget()
		assert(r.forest.economy==2 and r.sky.drops.amount==80 and r.forest.pond_fx.economy==2)
		assert(not r.forest.light.shadow_enabled and r.profile.data.options==options)
		game.pacing.economy=0
		game.apply_render_budget()
		assert(r.forest.economy==0 and r.profile.data.options==options)
		assert(r.field and r.evacuation==s.raid)
		assert(r.forest.autumn==(not s.raid))
		assert((r.forest.bark.get_shader_parameter("autumn")==true)==r.forest.autumn)
		assert(r.world.targets.size()==16)
		assert(r.riding==(not s.raid))
		if s.raid:
			var position=r.player.position
			var bag=sq.my_unit.bag.duplicate()
			var pigeon=sq.state.flights[4]
			r.player.position=sq.pos(pigeon)
			sq.my_unit.bag=[]
			assert(not r.navigation().label.contains("Pigeon"))
			sq.my_unit.bag=[11]
			assert(r.navigation().label=="Call Pigeon")
			sq.my_unit.bag=[]
			pigeon.due=sq.state.elapsed+15
			assert(r.navigation().label=="Stay in ring" and r.navigation().inbound)
			pigeon.due=0
			sq.my_unit.bag=bag
			r.player.position=position
		elif r.riding: assert(r.navigation().is_empty())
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
			assert(r.player.entry_view>0 and r.drop_cinematic)
			if kind=="solo":
				pad.look=Vector2(16,0)
				await physics_frame
				await physics_frame
				assert(r.player.entry_view==0 and not r.drop_cinematic)
			for frame in 72: await physics_frame
			assert(not is_instance_valid(r.drop_bird) and r.player.gliding and r.player.position.y<30)
			assert(r.visible and r.player.collision_mask==1)
			assert(r.units[int(s.players.back().id)].collision_layer==2)
			if kind=="solo":
				for frame in 600:
					await physics_frame
					if not r.landing: break
				assert(not r.landing and r.player.collision_mask==3)
				assert(room.orders.count(["landed",0])==1)
				var saved_zone=sq.state.zone
				sq.state.zone={"x":r.player.position.x+60,"z":r.player.position.z,"r":25}
				assert(r.navigation().kind=="danger")
				sq.state.zone=saved_zone
				s.players[0].botGrace=12
				s.step+=1
				for frame in 3: await physics_frame
				assert(sq.my_unit.botGrace==12)
				s.players[0].botGrace=0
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
		# The same manual interaction opens the new chests in both modes.
		var saved=r.player.position
		assert(r.sites.host_cases.size()==4)
		for id in range(1,5):
			var index=r.sites.host_cases[id]
			var entry=sq.state.boxes[index]
			assert(r.sites.POINTS[id-1]==Vector2(entry.x,entry.z))
			assert(r.sites.GUNS[id-1]==sq.FINDS[int(entry.item)])
			r.player.position=sq.pos(entry)+Vector3.BACK*1.2
			r.contextual()
			assert(r.case_near==index and r.prompt.begins_with("Alarmed"))
			r.interact()
			assert(room.orders.back()==["openGun",index])
			entry.taken=true
			entry.rang=sq.state.step
			assert(r.sites.status(r,id)==12)
		r.player.position=saved
		s.broken=[5,12,14]
		s.cones=[{"id":14,"x":-34,"z":-22,"y":0}]
		s.players[0].airborne=false
		s.players[0].bag=[7,4]
		s.players[0].y=2
		s.players[0].hp=90
		s.players[0].x=1
		s.players[0].z=63
		s.players[0].source=s.players.back().id
		s.players[0].hurtAt=s.step+1
		s.step+=1
		for n in 6: await physics_frame
		assert(r.world.rolling.has(14))
		assert(r.feedback.warnings.size()==1)
		var attacker=s.players.back()
		var offset=Vector2(attacker.x-1,attacker.z-63)
		assert(absf(angle_difference(r.feedback.warnings[0].bearing,offset.angle()))<.001)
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
		if kind in ["duo","solo"]:
			var foe=s.players.back()
			var target=r.units[int(foe.id)]
			var mine=s.players[0]
			r.damage(target,18,r.player.position,true,true)
			assert(room.hits.back()==[int(foe.id),18,false,true])
			assert(r.feedback.numbers.is_empty() and r.player.hit<=0)
			mine.confirms=[{"seq":3,"target":foe.id,"amount":18,"armour":10,"broke":true,"head":true,"result":""}]
			s.step+=1
			for n in 3: await physics_frame
			assert(r.cracked and r.feedback.marker=="break" and r.feedback.numbers[0].head)
			s.step+=1
			for n in 3: await physics_frame
			assert(r.feedback.numbers[0].total==18)
			mine.confirms.append({"seq":6,"target":foe.id,"amount":16,"armour":0,"broke":false,"head":false,"result":"down"})
			var kill={"seq":7,"target":foe.id,"amount":0,"armour":0,"broke":false,"head":false,"result":"kill"}
			foe.hp=0
			if kind=="solo": mine.confirms.append(kill)
			s.step+=1
			for n in 3: await physics_frame
			if kind=="duo":
				assert(r.downed and r.streak==0 and r.feedback.marker=="down")
				for n in 40: await physics_frame
				mine.confirms.append(kill)
				s.step+=1
				for n in 3: await physics_frame
				assert(r.player.hit<=0 and r.feedback.numbers.is_empty())
			else: assert(r.feedback.marker=="kill")
			assert(not r.downed and r.elimination.contains(foe.name.to_upper()) and r.streak==1)
			s.step+=1
			for n in 3: await physics_frame
			assert(r.streak==1)
		if kind=="duo":
			s.players[0].out=true
			s.players[0].hp=0
			s.step+=1
			for n in 3: await physics_frame
			assert(not sq.finished() and not sq.banked)
		if s.raid:
			assert(r.insects.size()==7)
			assert(s.bugs.filter(func(b): return b.kind==0 and b.y== -20).size()==2)
			var fallen=s.players.back()
			fallen.hp=0
			fallen.bleed=300
			var bug=s.bugs.pop_back()
			s.players[0].confirms=[{"seq":1,"target":-bug.id,"amount":bug.hp,"armour":0,"broke":false,"head":false,"result":"kill"}]
			s.step+=1
			for n in 3: await physics_frame
			assert(r.feedback.marker=="kill" and r.feedback.numbers.back().total==bug.hp)
			assert(r.insects.size()==6 and r.units[int(fallen.id)].collision_layer==2)
		if kind in ["solo","raid"]:
			var stable=await check_dive_heading(r)
			if not stable:
				printerr("FAIL held thumb through dive recovery in ",kind)
				quit(1)
				return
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
		assert(not game.controls.relaxed)
		await process_frame
		print("PASS ",kind)
	quit()
