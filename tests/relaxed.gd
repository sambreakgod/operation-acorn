extends SceneTree

class Lobby:
	var enabled=false
	func patrol(guided): enabled=guided

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var profile=Profile.new()
	profile.path="user://relaxed-test.json"
	game.profile=profile
	game.menus.profile=profile
	var legacy=profile.data.duplicate(true)
	legacy.erase("relaxed_solo")
	assert(profile.validated(legacy) and legacy.relaxed_solo=="auto")
	legacy.relaxed_solo="maybe"
	assert(not profile.validated(legacy))
	assert(profile.relaxed_enabled(true) and not profile.relaxed_enabled(false))
	game.controls.mobile=true
	var lobby=Lobby.new()
	game.squad.bridge=lobby
	game.squad.patrol()
	assert(lobby.enabled)
	game.menus.change("Settings")
	var buttons=game.menus.frame.find_children("*","Button",false,false)
	var toggle=buttons.filter(func(b): return b.text.begins_with("Relaxed solo"))[0]
	assert(toggle.text.ends_with("On"))
	toggle.pressed.emit()
	var copy=Profile.new()
	copy.path=profile.path
	assert(copy.restore() and not copy.relaxed_enabled(true))
	game.squad.patrol()
	assert(not lobby.enabled)
	game.squad.waiting=false
	game.squad.bridge=null
	game.menus.toggle_relaxed()
	assert(copy.restore() and copy.relaxed_enabled(false))
	assert(not copy.data.auto_fire and copy.data.options.Assist==40)
	print("PASS save upgrade, Settings, lobby, desktop opt-in and touch opt-out")

	game.deploy()
	var r=game.raid
	var p=r.player
	assert(r.relaxed and r.easy and game.controls.sample(.016).relaxed_touch)
	var initial_position=p.position
	var first=r.forest.caches.filter(func(e): return e.place=="Forward supply")[0]
	p.position=first.object.position
	assert(r.navigation().kind=="loot")
	var items=first.items
	first.items={}
	assert(r.navigation().kind=="exit")
	first.items=items
	p.position=initial_position
	game.menus.toggle_relaxed()
	game.apply_options()
	assert(r.relaxed and game.controls.relaxed and not profile.relaxed_enabled(true))
	p.hurt(40,p.position+Vector3.RIGHT)
	assert(is_equal_approx(p.hp,86) and p.recovery_delay==3.0 and not p.recovering())
	p.recovery_delay=.01
	p.tick(.05,game.controls.sample(.05))
	assert(p.hp>86 and p.recovering())
	p.effects.Bleed=1
	assert(not p.recovering())
	p.effects.clear()
	r.easy=false
	p.hp=100
	p.hurt(50,p.position+Vector3.RIGHT)
	assert(is_equal_approx(p.hp,70))
	p.recovery_delay=0
	assert(p.recovering())
	p.hp=74.95
	p.tick(.05,game.controls.sample(.05))
	assert(p.hp==75 and not p.recovering())
	p.hp=0
	assert(not p.recovering())
	p.hp=100
	print("PASS match settings stay fixed, Easy recovery, Standard cap and no revival")

	p.position=Vector3(0,80,0)
	p.yaw=0
	p.pitch=0
	p.view(0)
	var eye=p.camera.global_position
	var forward=-p.camera.global_basis.z
	var right=p.camera.global_basis.x
	var plane=eye+forward*25
	var miss=eye+forward*110
	var target=r.spawn("Ant",plane)
	target.position=plane+right*1.2-Vector3.UP*target.mid
	r.relaxed=false
	assert(r.correct_aim(miss,40,90)==miss)
	r.relaxed=true
	var shift=(r.correct_aim(miss,40,90)-plane).dot(right)
	assert(shift>.75 and shift<1.2)
	assert(r.correct_aim(miss,0,90)==miss)
	assert(p.aim_friction(80,40)<.75 and p.aim_friction(80,0)==1 and p.aim_friction(960,40)==1)
	r.forest.solid(eye+forward*12,Vector3(6,6,.5))
	await physics_frame
	assert(r.correct_aim(miss,40,90)==miss)
	print("PASS near miss help, zero assist, fast turns and cover")
	game.return_home()
	assert(not game.controls.relaxed)
	quit()
