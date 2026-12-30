extends Node

var profile=Profile.new()
var controls=Controls.new()
var sfx=FieldSound.new()
var menus=Menus.new()
var hud=Visor.new()
var home
var companion
var squad=preload("res://scripts/ui/squad.gd").new()
var walk=preload("res://scripts/ui/walk.gd").new()
var scenery=[]
var portrait
var lens
var raid
var match_active=false
var splash=1.15
var previous="Title"
var show_map=false
var time=0.0
var loading=false
var pacing=preload("res://scripts/game/frame_pacing.gd").new()
var adaptive=false

func restore_progress():
	var restored=profile.restore()
	if profile.path!="user://oakwood.json" or OS.has_feature("web") or OS.has_feature("mobile"): return restored
	# Desktop data lives under the game title. Import each missing file
	# independently, newest title first, before the HUD reads its layout.
	var root=OS.get_user_data_dir().get_base_dir()
	for title in ["Squirrels Gone Nuts","Operation Acorn"]:
		var folder=root.path_join(title)
		if not restored and not FileAccess.file_exists(profile.path):
			var previous=Profile.new()
			previous.path=folder.path_join("oakwood.json")
			if previous.restore():
				profile.data=previous.data
				restored=true
				profile.save()
		if not FileAccess.file_exists(hud.layout.path):
			var layout=ConfigFile.new()
			if layout.load(folder.path_join("controls.cfg"))==OK and (layout.has_section("layout") or layout.has_section("buttons")):
				layout.save(hud.layout.path)
	return restored

func _ready():
	if "--test-profile" in OS.get_cmdline_user_args(): profile.path="user://automation.json"
	var restored=restore_progress()
	adaptive=controls.mobile or OS.has_feature("web")
	if adaptive: pacing.defaults(profile.data,restored)
	add_child(sfx)
	home_scene()
	var canvas=CanvasLayer.new()
	# Menus and touch feedback already update on render frames.
	canvas.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(canvas)
	canvas.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.controls=controls
	walk.main=self
	canvas.add_child(walk)
	walk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menus.main=self
	menus.profile=profile
	canvas.add_child(menus)
	menus.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	squad.main=self
	canvas.add_child(squad)
	squad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menus.mouse_filter=Control.MOUSE_FILTER_IGNORE
	menus.change("Splash")
	get_viewport().size_changed.connect(safe_area)
	safe_area()
	apply_options()
	if squad.bridge and squad.bridge.familyOnly():
		menus.change("Title")
		squad.adventure()
	elif squad.bridge and squad.bridge.botLink():
		menus.change("Title")
		squad.patrol()

func safe_area():
	controls.reset()
	if OS.has_feature("web") and controls.mobile:
		hud.inset=Vector2(32,8)
	elif OS.has_feature("mobile"):
		var safe=DisplayServer.get_display_safe_area()
		var window=DisplayServer.window_get_size()
		hud.inset=Vector2(safe.position.max(window-safe.end))*hud.size/Vector2(window)

func home_scene():
	if home: home.queue_free()
	home=Oakwood.new()
	home.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(home)
	home.setup(true,profile.data.pouch>2)
	Facilities.build(home,profile.data.rooms)
	home.light.shadow_enabled=profile.data.options.Shadows==1
	scenery=home.get_children()
	companion=MeshInstance3D.new()
	home.add_child(companion)
	set_companion()
	portrait=preload("res://scenes/squirrel.tscn").instantiate()
	home.add_child(portrait)
	portrait.build(profile.data.species,"Rifle",profile.data.style)
	portrait.position=Vector3(1.22,0,1.04)
	portrait.rotation.y=2.48
	lens=Camera3D.new()
	home.add_child(lens)
	lens.position=Vector3(0,1.24,4.54)
	lens.fov=40
	lens.look_at(Vector3(.27,1.08,1))
	lens.current=true
	sfx.blend(0)

func set_companion():
	companion.mesh=preload("res://scripts/art/neighbours.gd").build(profile.data.pet)
	companion.position=Vector3(1.91,.05,1.36)
	companion.rotation.y=3.43
	companion.scale=Vector3.ONE*(.46 if profile.data.pet=="Rabbit" else .62)

func apply_options():
	controls.relaxed=controls.mobile and raid!=null and raid.relaxed
	var opts=raid.profile.data.options if raid else profile.data.options
	AudioServer.set_bus_volume_db(0,linear_to_db(opts.Volume*.01))
	Engine.max_fps=opts.FPS
	pacing.configure(opts)
	apply_render_budget()

func apply_render_budget():
	# Display settings are a ceiling. The temporary budget applies to every
	# arena without touching a saved option, terrain collision or game clock.
	get_viewport().scaling_3d_scale=pacing.scale
	var opts=raid.profile.data.options if raid else profile.data.options
	var world=raid.forest if raid else home
	if not is_instance_valid(world): return
	var economy=pacing.economy if adaptive else 0
	var high=bool(opts.Shadows) and economy==0
	world.light.shadow_enabled=high
	world.detail(high,economy)
	if raid: raid.sky.detail(high,economy)

func deploy(entry=0,chapter=-1):
	if loading: return
	if not profile.deploy(chapter):
		menus.feedback="Over capacity or unable to save"
		menus.refresh()
		return
	loading=true
	home.queue_free()
	home=null
	raid=Raid.new()
	raid.relaxed=chapter<0 and profile.relaxed_enabled(controls.mobile)
	add_child(raid)
	raid.start(profile,sfx,entry,chapter)
	apply_options()
	if controls.mobile and chapter<0:
		raid.message("Left thumb moves   •   Tap Use near a crate to choose supplies" if raid.easy else "Left thumb moves   •   Swipe to look   •   Drag the gold trigger to shoot")
	raid.settled.connect(func(): menus.change("Results"))
	raid.inspect_requested.connect(func(): menus.Salvage.inspect_loot(menus))
	hud.raid=raid
	menus.change("")
	loading=false

func return_home():
	raid.queue_free()
	raid=null
	hud.raid=null
	home_scene()
	apply_options()
	menus.change("Treehouse")

func dress(style):
	var angle=portrait.rotation.y
	portrait.hide()
	portrait.queue_free()
	portrait=preload("res://scenes/squirrel.tscn").instantiate()
	home.add_child(portrait)
	portrait.build(profile.data.species,primary(),style)
	portrait.equip(primary(),profile.data.kit)
	portrait.position=Vector3(1.22,0,1.04)
	portrait.rotation.y=angle

func primary():
	for id in profile.data.kit:
		if id in Catalog.GUNS: return id
	return "Sling"

func mode(page):
	pacing.restart()
	if match_active and squad.bridge:
		squad.bridge.pauseSolo(page not in ["","Crate"])
		# Online matches continue with the last transmitted pose while menus
		# suspend local physics. Never leave a frozen dodge on the host.
		if page!="" and raid.field and not squad.finished() and squad.my_unit.hp>0:
			raid.player.dodge=0.0
			raid.send_pose()
	if page!="Walk": walk.leave(page)
	if home and not match_active:
		home.env.fog_enabled=true
		for node in scenery:
			if node is Node3D and node!=home.light: node.show()
		home.visible=page not in ["Splash","Title","Extraction"]
		companion.visible=page in ["Walk","Treehouse"]
		if page=="Treehouse": set_companion()
		portrait.rotation.y=2.48
		if page in ["Treehouse","Wardrobe"]: portrait.equip(primary(),profile.data.kit)
		else: portrait.equip("Sling" if page=="Title" else "Rifle")
	controls.reset()
	if controls.web_input: controls.web_input.enable(page in ["","Walk"])
	if page=="Layout": hud.layout.begin()
	else:
		hud.layout.editing=false
		hud.layout.drag=""
	show_map=page=="Map"
	hud.mapping=show_map
	if show_map: hud.chart=raid.levels.layer(raid.player.position)
	hud.queue_redraw()
	hud.visible=page=="" or show_map or hud.layout.editing
	menus.visible=not hud.visible and page!="Walk"
	if page=="Walk": walk.enter()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if page=="" and not controls.mobile and not (match_active and raid.riding) else Input.MOUSE_MODE_VISIBLE

func back():
	if menus.state=="Salvage":
		menus.change(menus.salvage_origin)
		return
	if menus.state in ["Lockers","Mastery"]:
		menus.change("Storage")
		return
	if menus.state=="Crafting":
		menus.change(menus.bench.origin)
		return
	if menus.state=="Blueprints":
		menus.change("Workshop")
		return
	if menus.state=="Workshop":
		menus.change(menus.workshop_origin)
		return
	if menus.state=="Walk":
		walk.back()
		return
	if home and walk.visiting:
		menus.change("Walk")
		return
	match menus.state:
		"Title","Results": pass
		"Splash","Extraction": menus.change("Title")
		"How to play","Story Mode": menus.change("Extraction")
		"Field tips","Combat tips": menus.change("How to play")
		"Gear","Pack","Paused","Map","Crate": menus.change("")
		"Settings": menus.change("Paused" if raid else previous)
		"Treehouse": menus.change("Title")
		_: menus.change("Treehouse")

func abandon():
	if match_active:
		squad.leave_match()
		return
	menus.change("")
	raid.end("Abandoned")

func quit_game():
	get_tree().quit()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(menus): menus.swipe.clear()
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED] and raid and menus.state=="" and raid.outcome=="":
		menus.change("Paused")

func _input(event):
	if squad.waiting and (not match_active or squad.finished()):
		if squad.visible:
			if controls.web_input and (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse): return
			squad.handle(event)
		get_viewport().set_input_as_handled()
		return
	if walk.visible:
		if controls.web_input and (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse): return
		walk.handle(event)
		get_viewport().set_input_as_handled()
		return
	if hud.layout.editing:
		var result=hud.layout.handle(event)
		if event.is_action_pressed("pause") or result=="cancel" or (result=="save" and hud.layout.commit()):
			menus.change("Paused")
		hud.queue_redraw()
		get_viewport().set_input_as_handled()
		return
	if menus.state!="":
		if menus.swipe.handle(menus,event):
			get_viewport().set_input_as_handled()
			return
		var close_map=event.is_action_pressed("map")
		if event is InputEventScreenTouch: close_map=event.pressed
		if event is InputEventMouseButton: close_map=event.pressed and not controls.mobile
		if show_map and hud.chart_input(event):
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("pause") or (menus.state in ["Gear","Pack","Crate","Salvage"] and event.is_action_pressed("bag")) or (show_map and close_map):
			back()
			get_viewport().set_input_as_handled()
		return
	if not raid or raid.outcome!="": return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_F8,KEY_T] and OS.is_debug_build():
		raid.fast=not raid.fast
		raid.message("Clock ×30" if raid.fast else "Clock ×1")
	if controls.web_input and (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse):
		return
	raid_input(event)

func raid_input(event):
	if match_active and raid.field and squad.field_input(event): return
	controls.handle(event,hud.size.x)
	for key in ["pause","bag","map"]:
		if controls.taps.has(key):
			menus.change({"pause":"Paused","bag":"Gear","map":"Map"}[key])
			get_viewport().set_input_as_handled()
			break

func _physics_process(dt):
	if squad.waiting:
		squad.poll(dt)
		if not match_active or squad.finished(): return
		if squad.my_unit.hp<=0:
			if raid.field and not squad.my_unit.out and not squad.my_unit.get("boarded",false):
				var move=controls.sample(dt).move.rotated(-raid.player.yaw)
				squad.bridge.command("crawl",move.x,move.y)
			return
	if walk.visible:
		if controls.web_input:
			var batch=controls.web_input.drain()
			if batch:
				for row in JSON.parse_string(batch):
					walk.handle(controls.web_event(row,walk.size))
					if not walk.visible: return
		walk.tick(dt)
		return
	if raid and menus.state=="":
		if controls.web_input and raid.outcome=="":
			var batch=controls.web_input.drain()
			if batch:
				for row in JSON.parse_string(batch):
					raid_input(controls.web_event(row,hud.size))
					if menus.state!="": return
		var cmd=controls.sample(dt)
		if controls.mobile and hud.layout.simple: cmd.simple_touch=true
		var climbing=raid.player.climbing
		var cooldown=raid.player.cooldown
		raid.tick(dt,cmd)
		if match_active: raid.send_pose()
		if raid.hook.active: controls.aiming=false
		if climbing or raid.player.slide_time>0: controls.crouching=false
		if raid.player.cooldown>cooldown or raid.player.busy>0: controls.fire_buffer=0
		hud.queue_redraw()

func _process(dt):
	if squad.visible and not match_active: return
	if adaptive and raid and menus.state=="" and raid.outcome=="" and not (match_active and raid.riding) and pacing.sample(dt):
		apply_render_budget()
	time+=dt
	menus.swipe.tick(dt)
	if menus.state=="Splash":
		splash-=dt
		if splash<=0: menus.change("Title")
	if home and home.visible and not match_active and not walk.visible:
		portrait.pose(dt)
		var lobby=menus.state in ["Treehouse","Wardrobe"]
		if lobby:
			companion.position.y=.055+.063*pow(maxf(0,sin(time*3.1)),4)
			companion.rotation.y=2.82+sin(time*1.72)*.22
		var center=1.34 if lobby else .27
		lens.position.x=sin(time*.33)*.062+(center if lobby else 0.0)
		lens.look_at(Vector3(center,1.08,1))
		if lobby: lens.fov=rad_to_deg(2*atan(.464*maxf(1,menus.size.y/720.0)))
		else: lens.fov=40
		hud.queue_redraw()
