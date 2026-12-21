extends SceneTree

# Use the same exported host snapshots as modes.gd. Keep the actors above
# terrain so a random tree cannot block the test trajectory.
class Recorder:
	var clips=[]
	func at(clip,_point,_gain): clips.append(clip)
	func play(_clip,_gain=1.0): pass

func _initialize():
	if not "--test-profile" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.menus.change("Title")
	game.profile.data.sound_cues=true
	var sq=game.squad
	var s=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("OAK_TEST_DIR")+"/raid.json"))
	var mine=s.players[0]
	var human=s.players[1]
	var bot=s.players[2]
	for p in [mine,human,bot]:
		p.merge({"x":4,"y":80,"z":1,"tx":-4,"ty":80,"tz":1,"shots":3},true)
	mine.x=0
	mine.z=0
	s.boxes[0].merge({"taken":true,"by":bot.id,"x":4,"y":80,"z":1},true)
	s.teams[int(bot.team)]+=1
	sq.start_match(s,0)
	var arena=sq.arena
	assert(arena.audio_cues.marks.is_empty() and sq.traces.is_empty())
	var recorder=Recorder.new()
	arena.sound=recorder
	bot.shots+=1
	bot.reload=10
	s.step+=1
	sq.match_frame(s)
	sq.match_frame(s)
	assert(recorder.clips==[bot.gun,"whiz","reload"])
	assert(sq.traces.size()==1)
	recorder.clips.clear()
	bot.run=true
	for i in 6:
		bot.x+=.3
		bot.reload-=1
		s.step+=1
		sq.match_frame(s)
	assert(recorder.clips==["step"])
	recorder.clips.clear()
	bot.hidden=true
	bot.shots+=1
	mine.shots+=1
	s.step+=1
	sq.match_frame(s)
	bot.hidden=false
	bot.glide=1
	bot.shots+=1
	s.step+=1
	sq.match_frame(s)
	bot.glide=0
	s.step+=1
	sq.match_frame(s)
	assert(recorder.clips.is_empty())
	human.shotGun="Sling"
	human.shots+=1
	human.reloadingAt=s.step
	s.step+=1
	sq.match_frame(s)
	assert(recorder.clips==["Sling","reload"])
	recorder.clips.clear()
	for i in [1,2]:
		var who=mine if i==1 else bot
		s.boxes[i].merge({"taken":true,"by":who.id,"x":3,"y":80,"z":1},true)
		s.teams[int(who.team)]+=1
	s.flights[0].merge({"x":0,"y":80,"z":0,"due":s.elapsed+2},true)
	for i in 2:
		s.step+=1
		sq.match_frame(s)
	assert(recorder.clips==["crate","eagle"])
	sq.leave_match()
	await process_frame
	print("PASS remote shots, whiz, steps, reloads, boxes, eagle and duplicate/hidden/self suppression")
	quit()
