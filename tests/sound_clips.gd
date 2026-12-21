extends SceneTree

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	var sound=FieldSound.new()
	root.add_child(sound)
	var unique={}
	for id in ["crate","leaves","whiz","eagle"]:
		var clip=sound.streams[id]
		var data=clip.data
		assert(data==sound.synth(id,sound.TONES[id]).data)
		assert(not clip.stereo and clip.loop_mode==AudioStreamWAV.LOOP_DISABLED)
		assert(data.decode_s16(0)==0 and data.decode_s16(data.size()-2)==0)
		var peak=0
		var energy=0.0
		for i in range(0,data.size(),2):
			var value=absi(data.decode_s16(i))
			peak=maxi(peak,value)
			energy+=float(value)*value
		var rms=sqrt(energy*2/data.size())/32768.
		print(id," peak ",peak," RMS ",linear_to_db(rms)," dB")
		assert(peak<32000 and rms>.05 and rms<.42)
		unique[hash(data)]=true
	assert(unique.size()==4 and sound.spatial.size()==8)
	print("PASS four unique, non-clipping spatial clips")
	if "--capture" in OS.get_cmdline_user_args():
		await stereo(sound)
	quit()

# Run with --headless -s tests/sound_clips.gd -- --test-profile --capture
# without --fixed-fps. The mixer advances in real time on its own thread.
func stereo(sound):
	var camera=Camera3D.new()
	root.add_child(camera)
	camera.current=true
	var capture=AudioEffectCapture.new()
	capture.buffer_length=.75
	var index=AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0,capture)
	await create_timer(.2).timeout
	for x in [-8,8,0]:
		capture.clear_buffer()
		# Headless gameplay normally skips playback on the dummy driver.
		sound._play_at("Rifle",Vector3(x,0,-2 if x else -55),1.,1.)
		await create_timer(.38).timeout
		var n=capture.get_frames_available()
		assert(n>0)
		var energy=Vector2.ZERO
		for frame in capture.get_buffer(n): energy+=frame*frame
		energy/=n
		if x<0: assert(energy.x>energy.y*2)
		elif x>0: assert(energy.y>energy.x*2)
		else: assert(minf(energy.x,energy.y)>.0000001)
	AudioServer.remove_bus_effect(0,index)
	print("PASS left, right and distant rifle audio")
