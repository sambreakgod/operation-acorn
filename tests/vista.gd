extends SceneTree

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	seed(352)
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await capture("splash")
	game.menus.change("Title")
	await capture("title")
	game.menus.change("Extraction")
	await capture("extraction")
	game.menus.change("Title")
	var sq=game.squad
	sq.enter(0)
	var sample={"step":1,"phase":"recover","timer":212,"kills":4,"players":[],"bugs":[{"id":1,"x":-3,"z":-1,"yaw":0,"kind":2,"hp":120}], "boxes":[{"x":5,"z":3,"taken":false},{"x":-12,"z":5,"taken":false},{"x":0,"z":-13,"taken":false}]}
	for i in 3:
		sample.players.append({"id":i,"x":i*3-2,"z":8-i*2,"hp":100,"yaw":0,"run":false,"shots":0,"tx":0,"tz":0,"ammo":18,"delay":0,"reload":0,"revive":0})
	sq.receive(sample)
	sq.animate(.05)
	await capture("squad")
	sample.phase="hold"
	sample.timer=5
	sample.step=2
	sq.receive(sample)
	sq.animate(.05)
	sq.cleanup()
	var original=game.profile.data.duplicate(true)
	sq.enter(0,0,true)
	var hunt=sample.duplicate(true)
	hunt.merge({"junior":true,"elapsed":11,"step":220,"phase":"recover","timer":289,"boxes":[]},true)
	for xy in [[-4,6],[9,9],[13,-3],[-10,-11],[3,-13],[-14,1],[5,2],[-6,-4],[0,13]]:
		hunt.boxes.append({"x":xy[0],"z":xy[1],"taken":false})
	for player in hunt.players:
		player.merge({"sign":3,"wave":18 if player.id==1 else 0,"bounce":0})
	hunt.bugs[0].kind=3
	hunt.bugs[0].x=-5
	hunt.bugs[0].z=2
	sq.receive(hunt)
	sq.animate(.05)
	await capture("adventures")
	hunt.bugs=[]
	hunt.phase="won"
	hunt.timer=0
	for item in hunt.boxes: item.taken=true
	sq.receive(hunt)
	sq.animate(.05)
	sq.cleanup()
	assert(original==game.profile.data)
	sq.enter(0,1800)
	var walls=sq.collision_map()
	assert(walls.size()>20)
	if "--dump-walls" in OS.get_cmdline_user_args():
		var f=FileAccess.open("/tmp/walls.json",FileAccess.WRITE)
		f.store_string(JSON.stringify(walls))
		f.close()
	sample.merge({"duration":1800,"elapsed":32,"queen":false,"defeated":false,"exit":-1,"phase":"recover","timer":1768,"boxes":[],"bugs":[]},true)
	for point in [[1,63],[-27,49],[18,34],[36,34],[-47,24],[48,-16],[-30,-27],[9,-49],[75,-62],[-69,72],[-55,-55],[26,8]]:
		sample.boxes.append({"x":point[0],"z":point[1],"taken":false})
	for player in sample.players: player.z+=61
	sq.receive(sample)
	sq.animate(.05)
	await capture("online")
	var old=game.profile.data.stash.duplicate()
	sample.phase="won"
	sample.exit=0
	sample.timer=0
	sample.boxes[0].taken=true
	sample.boxes[1].taken=true
	for player in sample.players: player.boarded=player.id==1
	sample.players[1].x=17
	sample.players[1].z=59
	sq.receive(sample)
	assert(game.profile.data.stash==old and not sq.banked)
	sample.players[0].boarded=true
	sample.players[0].x=17
	sample.players[0].z=59
	sq.receive(sample)
	sq.receive(sample)
	assert(sq.banked and game.profile.data.stash.get("Fibre",0)==old.get("Fibre",0)+3)
	var check=Profile.new()
	check.path=game.profile.path
	assert(check.restore() and check.data.stash==game.profile.data.stash)
	var old_kit=game.profile.data.kit
	game.profile.data.kit={"Pistol":1,"Seeds":12,"Helmet":1,"Pack":1}
	var kit=sq.loadout()
	assert(sq.stake(kit) and game.profile.data.kit=={"Seeds":12})
	assert(not sq.stake(kit))
	sq.banked=false
	sample.merge({"phase":"hold","rivals":true,"teams":[2,1,0,0],"contested":true,"timer":13,"drops":[{"x":20,"z":58}]},true)
	sample.players[1].x=14
	for i in range(3,12):
		var extra=sample.players[0].duplicate()
		extra.id=i
		extra.x=-40+i
		sample.players.append(extra)
	for player in sample.players:
		player.ammo=10
		player.merge({"team":player.id%4,"gun":"Pistol","kit":kit,"bag":[0,"Amber"],"out":false,"bleed":0,"armour":20,"mag":10,"frags":1},true)
	sq.receive(sample)
	sq.animate(.05)
	await capture("rivals")
	var patrol=sample.duplicate(true)
	patrol.bots=true
	patrol.merge({"phase":"standing","contested":false,"exit":-1,"zone":{"x":8,"z":7,"r":55},"left":7,"draw":false,"timer":300},true)
	patrol.teams=[2,0,0,0,0,0,0]
	for i in [12,13]:
		var bot=patrol.players[0].duplicate()
		bot.id=i
		bot.x=22
		bot.z=52+(i-12)*3
		patrol.players.append(bot)
	for player in patrol.players:
		player.bot=player.id>=2
		player.team=int(player.id/2)
	sq.receive(patrol)
	sq.animate(.05)
	await capture("overview")
	var planner=preload("res://scripts/ui/eagle_map.gd").new()
	planner.target=245
	var preview=planner.draw.bind(sq)
	var previous=sq.state
	var previous_unit=sq.my_unit
	sq.my_unit=null # Suppress the legacy squad HUD while drawing the flight preview.
	sq.state=previous.duplicate(true)
	sq.state.merge({"map":0,"flight":{"x":.8,"z":-.6},"step":72,"elapsed":3.6},true)
	sq.draw.connect(preview)
	sq.queue_redraw()
	await capture("eagle")
	sq.draw.disconnect(preview)
	sq.state=previous
	sq.my_unit=previous_unit
	sq.queue_redraw()
	assert(sq.bodies.size()==14 and sq.bots)
	assert(not sq.bird.visible)
	patrol.players[0].out=true
	patrol.players[0].hp=0
	sq.receive(patrol)
	assert(sq.watching().id==1)
	patrol.players[0].out=false
	patrol.players[0].hp=100
	patrol.players[0].x=40
	patrol.phase="won"
	patrol.left=1
	for scout in patrol.players:
		if scout.bot:
			scout.hp=0
			scout.out=true
	var saved=game.profile.data.stash.duplicate()
	sq.receive(patrol)
	sq.animate(.05)
	sq.receive(patrol)
	assert(not sq.bird.visible and sq.banked and game.profile.data.stash.Amber==saved.get("Amber",0)+1)
	sq.banked=false
	game.profile.data.stash=saved
	sample.phase="won"
	sample.contested=false
	var before=game.profile.data.stash.duplicate()
	sq.receive(sample)
	sq.receive(sample)
	assert(sq.banked and game.profile.data.stash.Pistol==before.get("Pistol",0)+1)
	assert(check.restore() and check.data.kit=={"Seeds":12} and check.data.stash.Amber==before.get("Amber",0)+1)
	game.profile.data.kit=old_kit
	game.profile.data.stash=old
	game.profile.save()
	sq.cleanup()
	patrol.phase="standing"
	patrol.left=7
	patrol.players[1].x=-2
	patrol.players[1].z=69
	for scout in patrol.players:
		scout.hp=100
		scout.out=false
		if scout.bot:
			scout.x=scout.id-7
			scout.z=48
	game.controls.mobile=true
	sq.start_match(patrol,0)
	await physics_frame
	await capture("patrol")
	assert(game.hud.visible and game.controls.buttons.has_all(["fire","aim","jump"]))
	sq.finish_match()
	game.controls.mobile=false
	game.menus.change("Treehouse")
	await capture("treehouse")
	game.menus.change("Crafting")
	await capture("crafting")
	game.menus.change("Storage")
	game.menus.change("Mastery")
	await capture("mastery")
	game.deploy()
	await physics_frame
	game.set_physics_process(false)
	var r=game.raid
	var w=r.forest
	var lens=Camera3D.new()
	var sky=w.skyline
	assert(sky.litter.size()>0 and not sky.stars.visible)
	assert(w.terra.material_override.get_shader_parameter("terrain"))
	for high in [true,false]:
		w.detail(high)
		assert(sky.litter[0].visibility_range_end==(34 if high else 16))
	r.sky.tick(r,1./60.)
	await capture("trail")
	w.set_autumn(true)
	w.detail(true)
	w.cycle(r.clock.sky_time(),r.player.position)
	r.sky.tick(r,1./60.)
	await capture("harvest")
	w.set_autumn(false)
	w.detail(false)
	w.cycle(r.clock.sky_time(),r.player.position)
	r.sky.tick(r,1./60.)
	game.menus.change("Map")
	await capture("atlas")
	game.menus.change("")
	var p=r.player
	p.loaded[p.weapon]=1
	p.reload()
	p.busy=p.action_duration*.4
	var stag=r.spawn("Stag",Oakwood.at(Vector2(-2,64))+Vector3.UP*.15)
	stag.target=p
	stag.windup=.21
	p.timing.warn(r)
	game.hud.queue_redraw()
	await capture("combat")
	p.busy=0
	stag.armour.fit(stag,10)
	r.damage(stag,24,p.position,true)
	game.hud.queue_redraw()
	await capture("impact")
	r.profile.data.sound_cues=true
	r.audio_cues.add_mark("step",p.position+Vector3(-4,0,-6))
	r.audio_cues.add_mark("shot",p.position+Vector3(15,0,4))
	r.audio_cues.add_mark("crate",p.position+Vector3(-8,0,5))
	game.hud.queue_redraw()
	await capture("sound-cues")
	r.profile.data.sound_cues=false
	game.hud.hide()
	# Sample the actual battle batches at a fixed age while simulation is paused.
	r.fx.tick(4.)
	p.model.equip("Rifle")
	r.fx.muzzle(p.model.flare.global_position,Vector3.FORWARD,"Rifle")
	r.fx.explode(Oakwood.at(Vector2(1.8,63)),5.2)
	r.fx.tick(.14)
	await capture("blast")
	r.fx.tick(4.)
	r.fx.explode(Oakwood.at(Vector2(1.8,63)),5.4,true)
	r.fx.tick(.18)
	await capture("pulse")
	r.fx.tick(4.)
	r.add_child(lens)
	lens.current=true
	lens.far=650
	lens.fov=58
	w.camera_clearance(0.,0.)
	var cover=Oakwood.at(Vector2(-4,61))+Vector3.UP
	var hit=r.ray(cover+Vector3.BACK,cover)
	assert(hit and hit.collider.get_meta("surface")=="wood")
	r.fx.impact(hit.position,hit.normal,hit.collider)
	r.fx.tick(.11)
	lens.global_position=hit.position+Vector3(.9,.42,1.53)
	lens.look_at(hit.position+Vector3.UP*.11)
	await capture("bark")
	r.fx.tick(4.)
	# The camera stays fixed while the breeze moves the same trail-edge plants.
	lens.position=Oakwood.at(Vector2(4.2,71.7))+Vector3.UP*1.18
	lens.look_at(Oakwood.at(Vector2(3.4,68.5))+Vector3.UP*.73)
	for view in ["breeze","gust"]:
		for i in 55: r.sky.tick(r,1./60.)
		await capture(view)
	await action_views(r,lens)
	lens.global_position=Vector3(12,11,-92)
	lens.look_at(Vector3(0,9,-115))
	w.cycle(240,lens.global_position)
	await capture("mill")
	lens.global_position=Vector3(32,70,46)
	lens.look_at(Vector3(-20,33,-90))
	w.cycle(1490,lens.global_position)
	await capture("ridge")
	w.cycle(1690,lens.global_position)
	sky.update(lens.global_position,1.,0.)
	assert(sky.stars.visible)
	lens.look_at(Vector3(-20,88,-90))
	await capture("stars")
	sky.update(Vector3.DOWN*20,1.,0.)
	assert(not sky.stars.visible)
	game.queue_free()
	await process_frame
	quit()

# Drive the actual rig on a clear branch. These images check silhouettes,
# hand contacts and folded gear without having to pause a live match by hand.
func action_views(r,lens):
	var set_piece=Node3D.new()
	r.add_child(set_piece)
	set_piece.position=Vector3(0,4,69)
	var log_mesh=Carve.new()
	log_mesh.beam(Vector3(-5,-.78,0),Vector3(5,-.78,0),.79,.79,"78452b",16)
	log_mesh.beam(Vector3(-5,-.56,.42),Vector3(5,-.56,.42),.21,.21,"95643b")
	log_mesh.beam(Vector3(-3.12,-1,0),Vector3(-3.12,4,0),.49,.49,"8c5c33",12)
	log_mesh.attach(set_piece)
	var rigs=[]
	for i in 3:
		var actor=load("res://scenes/squirrel.tscn").instantiate()
		set_piece.add_child(actor)
		actor.build(["Grey","Red","Fox"][i],["Rifle","Scatter","Blaster"][i])
		actor.position.x=2.34*(i-1)
		actor.rotation.y=2.03 if i==0 else 2.32
		rigs.append(actor)
	lens.fov=36
	lens.position=set_piece.position+Vector3(0,1.97,6.35)
	lens.look_at(set_piece.position+Vector3(0,1.32,0))
	for i in 42:
		rigs[0].travel=Vector3.UP*3.5
		rigs[0].pose(1./60.,3.5,"climb")
		rigs[1].travel=Vector3.FORWARD*8.5
		rigs[1].pose(1./60.,8.5,"sprint")
		rigs[2].progress=i/84.
		rigs[2].pose(1./60.,0.,"reload")
	rigs[0].position.y=.48
	await capture("stride")
	rigs[0].position.y=0.
	for i in 12:
		rigs[0].travel=Vector3(0,2,-4)
		rigs[0].pose(1./60.,4.,"air")
		rigs[1].phase=i/23.
		rigs[1].pose(1./60.,6.,"roll")
		rigs[2].phase=i/18.
		rigs[2].pose(1./60.,0.,"land")
	rigs[0].position.y=.83
	await capture("tuck")
	lens.fov=58
	set_piece.queue_free()

func capture(id):
	for i in 4: await process_frame
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var picture=root.get_texture().get_image()
	if picture.save_jpg(OS.get_environment("RUNNER_TEMP")+"/oakwood-"+id+".jpg",.88)!=OK:
		quit(1)
