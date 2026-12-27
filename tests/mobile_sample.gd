extends SceneTree

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func foliage_count(w):
	var n=0
	for clump in w.lod:
		var m=clump.multimesh
		n+=m.instance_count if m.visible_instance_count<0 else m.visible_instance_count
	return n

func run():
	seed(761)
	var start=Time.get_ticks_msec()
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	var ready=Time.get_ticks_msec()
	game.profile=Profile.new()
	game.profile.path="user://mobile-sample.json"
	game.profile.data.options.Shadows=0
	game.profile.data.options.Resolution=70
	game.adaptive=true
	game.apply_options()
	game.deploy()
	game.set_physics_process(false)
	print("Main scene ms ",ready-start," deploy ms ",Time.get_ticks_msec()-ready)
	var p=game.raid.player
	p.position=Oakwood.at(Vector2(0,65))
	p.pitch=-.145
	p.yaw=0
	p.rotation.y=0
	p.view(.016)
	game.raid.forest.cycle(0,p.position)
	for i in 10: await process_frame
	var w=game.raid.forest
	var r=game.raid
	var baseline=foliage_count(w)
	var collision_count=w.find_children("*","CollisionShape3D",true,false).size()
	var cache_count=w.caches.size()
	var tree_range=w.tree_lods[0][0].visibility_range_end
	var enemies=r.enemies.size()
	var options=r.profile.data.options.duplicate()
	var start_tick=Engine.physics_ticks_per_second
	var sky_start=w.sky_at
	w.sync_sky(10,0.,1./60)
	assert(w.sky_at==10)
	w.sync_sky(10.016,.2,1./60)
	assert(w.sky_at==10)
	w.sync_sky(1500,.2,1./60)
	assert(w.sky_at==1500)
	for level in [1,2]:
		game.pacing.economy=level
		game.apply_render_budget()
		assert(w.economy==level and w.pond_fx.economy==level)
		assert(w.weather.get_shader_parameter("economy") and w.terra.material_override.get_shader_parameter("economy"))
		assert(w.find_children("*","CollisionShape3D",true,false).size()==collision_count)
		assert(w.caches.size()==cache_count and r.enemies.size()==enemies)
		assert(w.tree_lods[0][0].visibility_range_end==tree_range)
		assert(r.profile.data.options==options and Engine.physics_ticks_per_second==start_tick)
		var count=foliage_count(w)
		assert(count<baseline*(.76 if level==1 else .52))
		print("Budget ",level,": ",count," decorative instances vs ",baseline,", ",w.dust.amount," dust, ",r.sky.drops.amount," rain, ",w.drift.budget," falling leaves")
		assert(r.sky.drops.amount==(140 if level==1 else 80))
		assert(w.drift.budget==(12 if level==1 else 7))
		p.position=w.pond_fx.CENTER+Vector3(1,0,1)
		w.pond_fx.tick(p,.016)
		if level==2: assert(w.pond_fx.material.get_shader_parameter("reflected")==0.)
	game.pacing.economy=0
	game.apply_render_budget()
	assert(foliage_count(w)==baseline and not w.weather.get_shader_parameter("economy"))
	assert(w.drift.budget==21 and r.sky.drops.amount==255)
	assert(w.pond_fx.economy==0)
	print("PASS mobile budgets preserve collision, loot, rivals, settings and fixed simulation")
	game.queue_free()
	await process_frame
	quit()
