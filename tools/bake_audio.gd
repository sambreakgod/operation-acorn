extends SceneTree

func _initialize():
	seed(5272)
	var bank=preload("res://scripts/game/sound_bank.gd").new()
	var generator=FieldSound.new()
	for key in generator.TONES:
		bank.clips[key]=generator.synth(key,generator.TONES[key])
	generator.free()
	var error=ResourceSaver.save(bank,"res://assets/woodland.res",ResourceSaver.FLAG_COMPRESS)
	print("Baked ",bank.clips.size()," sounds. Result ",error)
	quit(error)
