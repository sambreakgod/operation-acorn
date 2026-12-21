extends SceneTree

const Compass=preload("res://scripts/ui/sound_compass.gd")

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	var p=Profile.new()
	var old=p.data.duplicate(true)
	old.erase("sound_cues")
	assert(p.validated(old) and not old.sound_cues)
	old.sound_cues="on"
	assert(not p.validated(old))
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile.data.sound_cues=false
	# Toggle from a disposable match profile. Only preferences are persisted.
	var kit=preload("res://scripts/game/standing.gd").MatchProfile.new()
	kit.data.coins=game.profile.data.coins+500
	game.menus.profile=kit
	game.menus.change("Settings")
	for button in game.menus.frame.get_children():
		if button is Button and button.text.begins_with("Visual sound cues"):
			button.pressed.emit()
			break
	assert(kit.data.sound_cues and game.profile.data.sound_cues)
	p.path=game.profile.path
	assert(p.restore() and p.data.sound_cues and p.data.coins==game.profile.data.coins)

	var origin=Vector3(30,4,-8)
	var marks=[]
	for i in Compass.ACCENTS.size():
		var direction=Vector3.RIGHT.rotated(Vector3.UP,-i*TAU/6)
		marks.append({"kind":Compass.ACCENTS.keys()[i],"point":origin+direction*6,"life":.8,"duration":1.0})
	var shot={"kind":"shot","point":origin+Vector3.RIGHT*30,"life":.95,"duration":1.0}
	marks.append(shot)
	marks.append({"kind":"step","point":origin+Vector3.RIGHT*5,"life":.62,"duration":.62})
	marks.append({"kind":"step","point":origin+Vector3.FORWARD,"life":0.0,"duration":1.0})
	var front=Compass.sectors(marks,origin,0)
	assert(front.size()==6 and front[0]==shot)
	assert(Compass.sectors(marks,origin,-PI/2)[9]==shot)
	assert(Compass.sectors(marks,origin,PI/2)[3]==shot)
	assert(Compass.sectors(marks,origin,PI)[6]==shot)
	var overlay=Control.new()
	root.add_child(overlay)
	overlay.size=Vector2(1280,720)
	overlay.draw.connect(func(): Compass.draw(overlay,marks,origin,0))
	overlay.queue_redraw()
	await process_frame
	await process_frame
	game.queue_free()
	overlay.queue_free()
	await process_frame
	print("PASS sound cue preference, match save isolation, compass directions and grouping")
	quit()
