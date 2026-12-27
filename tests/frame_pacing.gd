extends SceneTree

func _initialize():
	var pacing=preload("res://scripts/game/frame_pacing.gd").new()
	var data=Profile.new().data
	assert(is_physics_interpolation_enabled())
	pacing.defaults(data,false)
	assert(data.options.FPS==60 and data.options.Resolution==70)
	data.erase("smooth_defaults")
	data.options.FPS=30
	pacing.defaults(data,true)
	assert(data.options.FPS==60)
	data.options.FPS=30
	pacing.defaults(data,true)
	assert(data.options.FPS==30)
	pacing.configure(data.options)
	for i in 160: assert(not pacing.sample(1./30))
	data.options.FPS=60
	pacing.configure(data.options)
	for i in 120: assert(not pacing.sample(1./60))
	assert(not pacing.sample(.4))
	for i in 30: assert(not pacing.sample(1./30))
	for i in 240: pacing.sample(1./30)
	assert(is_equal_approx(pacing.scale,.5))
	assert(pacing.economy>0)
	for i in 400: pacing.sample(1./30)
	assert(pacing.economy==2)
	for i in 3900: pacing.sample(1./60)
	assert(is_equal_approx(pacing.scale,.7) and pacing.economy==0)
	# A 30 Hz choice gets the same protection while staying at 30 Hz.
	data.options.FPS=30
	data.options.Resolution=50
	pacing.configure(data.options)
	for i in 360: pacing.sample(1./23)
	assert(pacing.economy==2 and pacing.scale==.5 and pacing.goal==30)
	pacing.restart()
	assert(pacing.economy==2)
	assert(not pacing.sample(.33))
	for i in 1250: pacing.sample(1./30)
	assert(pacing.economy==0 and pacing.scale==.5)
	data.options.Resolution=70
	assert(data.options.Resolution==70)
	print("PASS interpolation, 30/60 preference, resolution and detail fallback, stall rejection and recovery")
	quit()
