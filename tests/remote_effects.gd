extends SceneTree

class Recorder:
	var muzzles=[]
	var impacts=[]
	var blasts=[]
	var booms=[]
	var ticks=0
	func muzzle(origin,aim,gun): muzzles.append([origin,aim,gun])
	func impact(point,normal,body): impacts.append([point,normal,body])
	func explode(point,radius,pulse): blasts.append([point,radius,pulse])
	func at(clip,point,_gain):
		if clip=="boom": booms.append(point)
	func tick(_dt): ticks+=1

func _initialize():
	if not "--test-profile" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.menus.change("Title")
	var sq=game.squad
	var s=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("OAK_TEST_DIR")+"/coop.json"))
	var mine=s.players[0]
	var mate=s.players[1]
	var rival=s.players[2]
	for u in [mine,mate,rival]:
		u.merge({"x":4,"y":80,"z":1,"tx":-4,"ty":80,"tz":1,"shots":3},true)
	mine.z=4
	rival.gun="Launcher"
	mate.blast={"x":0,"y":80,"z":1,"at":s.step}
	sq.start_match(s,0)
	var arena=sq.arena
	var wall=arena.forest.solid(Vector3(0,81,1),Vector3(1,3,3),false)
	game.set_physics_process(false)
	await physics_frame
	var original=arena.fx
	var audio=arena.sound
	var fx=Recorder.new()
	arena.fx=fx
	arena.sound=fx
	sq.match_frame(s)
	assert(fx.muzzles.is_empty())
	mate.gun="Cannon"
	mate.shots+=1
	mine.shots+=1
	s.step+=1
	sq.match_frame(s)
	sq.match_frame(s)
	assert(fx.muzzles==[[arena.partner.flare.global_position,Vector3.LEFT,"Cannon"]])
	assert(fx.impacts.size()==1 and fx.impacts[0][2]==wall)
	assert(fx.impacts[0][0].is_equal_approx(Vector3(.5,81,1)))
	assert(fx.impacts[0][1].is_equal_approx(Vector3.RIGHT))
	assert(fx.blasts.size()==1 and fx.blasts[0][1]==Catalog.GUNS.Cannon.blast and fx.blasts[0][2])
	assert(sq.traces.is_empty() and arena.audio_cues.marks.is_empty())
	rival.shots+=1
	s.step+=1
	sq.match_frame(s)
	assert(sq.traces.size()==1 and sq.traces[0][1]==fx.impacts[1][0])
	assert(fx.muzzles.size()==2 and fx.muzzles[1][2]=="Launcher")
	assert(fx.blasts.size()==2 and fx.blasts[1][1]==Catalog.GUNS.Launcher.blast and not fx.blasts[1][2])
	# Shooting into open air must not explode at the host's aim point.
	rival.tx=12
	rival.shots+=1
	s.step+=1
	sq.match_frame(s)
	assert(fx.muzzles.size()==3 and fx.impacts.size()==2 and fx.blasts.size()==2)
	# A fallback sling shot must not borrow the equipped cannon's blast.
	mate.shotGun="Sling"
	mate.shots+=1
	s.step+=1
	sq.match_frame(s)
	assert(fx.muzzles[3][2]=="Sling" and fx.impacts.size()==3 and fx.blasts.size()==2)
	assert(arena.partner.kick==0)
	mate.hidden=true
	mate.shots+=1
	s.step+=1
	sq.match_frame(s)
	mate.hidden=false
	rival.shots+=1
	s.step+=9
	sq.match_frame(s)
	s.step+=1
	sq.match_frame(s)
	assert(fx.muzzles.size()==4 and arena.last_confirm==0 and arena.bullets.is_empty())
	# The host may accept an event between sending tick N and emitting N+1.
	mate.blast={"x":1,"y":80,"z":2,"at":s.step}
	mine.blast={"x":4,"y":80,"z":1,"at":s.step}
	rival.blast={"x":-1,"y":80,"z":2,"at":s.step-2}
	s.step+=1
	sq.match_frame(s)
	sq.match_frame(s)
	s.step+=1
	sq.match_frame(s)
	assert(fx.blasts.size()==3 and fx.blasts.back()==[Vector3(1,80,2),5.2,false])
	assert(fx.booms==[Vector3(1,80,2)])
	arena.interpolate(.016)
	assert(fx.ticks==0)
	arena.world.cart_from=arena.clock.elapsed
	arena.world.passenger=true
	arena.tick(.016,{})
	assert(fx.ticks==1)
	mine.hp=0
	arena.interpolate(.016)
	assert(fx.ticks==2)
	arena.fx=original
	arena.sound=audio
	# Exercise the live renderer and damage receipts together.
	mine.hp=100
	mate.blast={"x":2,"y":80,"z":1,"at":s.step}
	mine.confirms=[{"seq":1,"target":rival.id,"amount":9,"armour":0,"broke":false,"head":false,"result":""}]
	s.step+=1
	sq.match_frame(s)
	assert(arena.last_confirm==1 and original.batches[original.RING].count==1)
	var sparks=original.batches[original.SPARK].count
	assert(sparks>0)
	s.step+=1
	sq.match_frame(s)
	assert(original.batches[original.RING].count==1 and original.batches[original.SPARK].count==sparks)
	sq.leave_match()
	await process_frame
	print("PASS remote teammate, rival, terrain and grenade effects, suppression and spectating")
	quit()
