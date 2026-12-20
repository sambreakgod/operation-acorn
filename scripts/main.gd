extends Node

var profile=Profile.new()
var controls=Controls.new()
var sfx=FieldSound.new()
var menus=Menus.new()
var hud=Visor.new()
var home
var portrait
var lens
var raid
var splash=1.15
var previous="Title"
var show_map=false
var time=0.0
var loading=false

func _ready():
	if "--test-profile" in OS.get_cmdline_user_args(): profile.path="user://automation.json"
	if not profile.restore() and OS.has_feature("mobile"):
		profile.data.options.merge({"Resolution":70,"Shadows":0,"FPS":30},true)
	add_child(sfx)
	home_scene()
	var canvas=CanvasLayer.new()
	add_child(canvas)
	canvas.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.controls=controls
	menus.main=self
	menus.profile=profile
	canvas.add_child(menus)
	menus.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menus.mouse_filter=Control.MOUSE_FILTER_IGNORE
	menus.change("Splash")
	get_viewport().size_changed.connect(safe_area)
	safe_area()
	apply_options()

func safe_area():
	if OS.has_feature("mobile"):
		var safe=DisplayServer.get_display_safe_area()
		var window=DisplayServer.window_get_size()
		hud.inset=Vector2(safe.position.max(window-safe.end))*hud.size/Vector2(window)

func home_scene():
	if home: home.queue_free()
	home=Oakwood.new()
	add_child(home)
	home.setup(true,profile.data.pouch>2)
	Facilities.build(home,profile.data.rooms)
	home.light.shadow_enabled=profile.data.options.Shadows==1
	portrait=preload("res://scenes/squirrel.tscn").instantiate()
	home.add_child(portrait)
	portrait.build(profile.data.species,"Rifle")
	portrait.position=Vector3(1.22,0,1.04)
	portrait.rotation.y=2.48
	lens=Camera3D.new()
	home.add_child(lens)
	lens.position=Vector3(0,1.24,4.54)
	lens.fov=40
	lens.look_at(Vector3(.27,1.08,1))
	lens.current=true
	sfx.blend(0)

func apply_options():
	var opts=profile.data.options
	AudioServer.set_bus_volume_db(0,linear_to_db(opts.Volume*.01))
	Engine.max_fps=opts.FPS
	get_viewport().scaling_3d_scale=clamp(opts.Resolution*.01,.5,1.0)
	var world=home if home else raid.forest
	world.light.shadow_enabled=bool(opts.Shadows)
	for clump in world.lod: clump.visibility_range_end=34 if opts.Shadows else 23

func deploy():
	if loading: return
	if not profile.deploy():
		menus.feedback="Over capacity or unable to save"
		menus.refresh()
		return
	loading=true
	home.queue_free()
	home=null
	raid=Raid.new()
	add_child(raid)
	raid.start(profile,sfx)
	raid.settled.connect(func(): menus.change("Results"))
	hud.raid=raid
	menus.change("")
	loading=false

func return_home():
	raid.queue_free()
	raid=null
	hud.raid=null
	home_scene()
	menus.change("Treehouse")

func mode(page):
	controls.reset()
	show_map=page=="Map"
	hud.mapping=show_map
	hud.queue_redraw()
	hud.visible=page=="" or show_map
	menus.visible=not hud.visible
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if page=="" and not controls.mobile else Input.MOUSE_MODE_VISIBLE

func back():
	match menus.state:
		"Title","Results": pass
		"Splash": menus.change("Title")
		"Pack","Paused","Map": menus.change("")
		"Settings": menus.change("Paused" if raid else previous)
		"Treehouse": menus.change("Title")
		_: menus.change("Treehouse")

func abandon():
	menus.change("")
	raid.end("Abandoned")

func quit_game():
	get_tree().quit()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED] and raid and menus.state=="" and raid.outcome=="":
		menus.change("Paused")

func _input(event):
	if menus.state!="":
		if event.is_action_pressed("pause") or (menus.state=="Pack" and event.is_action_pressed("bag")) or (show_map and (event.is_action_pressed("map") or event is InputEventScreenTouch or event is InputEventMouseButton)):
			back()
			get_viewport().set_input_as_handled()
		return
	if not raid or raid.outcome!="": return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_F8,KEY_T] and OS.is_debug_build():
		raid.fast=not raid.fast
		raid.message("Clock ×30" if raid.fast else "Clock ×1")
	controls.handle(event,hud.size.x)
	for key in ["pause","bag","map"]:
		if controls.taps.has(key):
			menus.change({"pause":"Paused","bag":"Pack","map":"Map"}[key])
			get_viewport().set_input_as_handled()
			break

func _physics_process(dt):
	if raid and menus.state=="":
		raid.tick(dt,controls.sample(dt))
		hud.queue_redraw()

func _process(dt):
	time+=dt
	if menus.state=="Splash":
		splash-=dt
		if splash<=0: menus.change("Title")
	if home:
		portrait.pose(dt)
		lens.position.x=sin(time*.33)*.102
		lens.look_at(Vector3(.27,1.08,1))
		hud.queue_redraw()
