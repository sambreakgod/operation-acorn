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
	for i in 1400: pacing.sample(1./60)
	assert(is_equal_approx(pacing.scale,.7))
	assert(data.options.Resolution==70)
	print("PASS interpolation, 30/60 preference, slow-frame response, stall rejection and resolution recovery")
	quit()
