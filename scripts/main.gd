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
const Glade=preload("res://scripts/ui/glade.gd")
var scenery=[]
var backdrop
var plinth
var portrait
var lens
var raid
var match_active=false
var splash=1.15
var previous="Title"
var show_map=false
var time=0.0
var loading=false

func _ready():
	if "--test-profile" in OS.get_cmdline_user_args(): profile.path="user://automation.json"
	var restored=profile.restore()
	# Desktop saves live in a folder named after the game. Copy a valid
	# old profile once, leaving the original untouched.
	if not restored and profile.path=="user://oakwood.json" and not OS.has_feature("web") and not OS.has_feature("mobile"):
		var previous_save=Profile.new()
		previous_save.path=OS.get_user_data_dir().get_base_dir().path_join("Operation Acorn/oakwood.json")
		if not FileAccess.file_exists(profile.path) and previous_save.restore():
			profile.data=previous_save.data
			restored=true
			profile.save()
	if not restored and (controls.mobile or OS.has_feature("web")):
		profile.data.options.merge({"Resolution":70,"Shadows":0,"FPS":30},true)
	add_child(sfx)
	home_scene()
	var canvas=CanvasLayer.new()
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
	add_child(home)
	home.setup(true,profile.data.pouch>2)
	Facilities.build(home,profile.data.rooms)
	home.light.shadow_enabled=profile.data.options.Shadows==1
	scenery=home.get_children()
	var layer=CanvasLayer.new()
	layer.layer=-1
	home.add_child(layer)
	# Cache the static canopy as a single texture until the screen changes.
	var paper=SubViewport.new()
	paper.disable_3d=true
	paper.render_target_update_mode=SubViewport.UPDATE_ONCE
	layer.add_child(paper)
	var art=Glade.new()
	paper.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop=TextureRect.new()
	layer.add_child(backdrop)
	backdrop.texture=paper.get_texture()
	backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
	backdrop.resized.connect(func():
		paper.size=Vector2i(backdrop.size).max(Vector2i(2,2))
		paper.render_target_update_mode=SubViewport.UPDATE_ONCE
	)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plinth=Glade.podium(home)
	title_scene(false)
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

func title_scene(active):
	backdrop.visible=active
	plinth.visible=active
	home.env.background_mode=Environment.BG_CANVAS if active else Environment.BG_COLOR
	home.env.background_canvas_max_layer=-1
	home.env.fog_enabled=not active
	for node in scenery:
		if node is Node3D and node!=home.light: node.visible=not active

func apply_options():
	var opts=profile.data.options
	AudioServer.set_bus_volume_db(0,linear_to_db(opts.Volume*.01))
	Engine.max_fps=opts.FPS
	get_viewport().scaling_3d_scale=clamp(opts.Resolution*.01,.5,1.0)
	var world=raid.forest if raid else home
	world.light.shadow_enabled=bool(opts.Shadows)
	world.detail(opts.Shadows)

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
	add_child(raid)
	raid.start(profile,sfx,entry,chapter)
	if controls.mobile and chapter<0:
		raid.message("Left thumb moves   •   Walk up to the crate for supplies" if raid.easy else "Left thumb moves   •   Swipe to look   •   Drag the gold trigger to shoot")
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
	if match_active and squad.bridge: squad.bridge.pauseSolo(page!="")
	if page!="Walk": walk.leave(page)
	if home and not match_active:
		title_scene(page=="Title")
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
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if page=="" and not controls.mobile else Input.MOUSE_MODE_VISIBLE

func back():
	if menus.state=="Salvage":
		menus.change("Pack")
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
		"Splash","How to play","Story Mode": menus.change("Title")
		"Field tips","Combat tips": menus.change("How to play")
		"Pack","Paused","Map": menus.change("")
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
		if event.is_action_pressed("pause") or (menus.state=="Pack" and event.is_action_pressed("bag")) or (show_map and close_map):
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
	controls.handle(event,hud.size.x)
	for key in ["pause","bag","map"]:
		if controls.taps.has(key):
			menus.change({"pause":"Paused","bag":"Pack","map":"Map"}[key])
			get_viewport().set_input_as_handled()
			break

func _physics_process(dt):
	if squad.waiting:
		squad.poll(dt)
		if not match_active or squad.finished() or squad.my_unit.hp<=0: return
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
	time+=dt
	menus.swipe.tick(dt)
	if menus.state=="Splash":
		splash-=dt
		if splash<=0: menus.change("Title")
	if home and not match_active and not walk.visible:
		portrait.pose(dt)
		var title=menus.state=="Title"
		var lobby=menus.state in ["Treehouse","Wardrobe"]
		if lobby:
			companion.position.y=.055+.063*pow(maxf(0,sin(time*3.1)),4)
			companion.rotation.y=2.82+sin(time*1.72)*.22
		var center=1.34 if lobby else .27
		lens.position.x=sin(time*.33)*.062+(center if lobby else 0.0)
		lens.look_at(Vector3(center,1.08,1))
		if title:
			# Keep the hero beside the menu on both 4:3 and wide screens.
			lens.fov=rad_to_deg(2*atan(.364*maxf(1,menus.size.y/720.0)))
			portrait.head.rotation.y+=.22
		elif lobby: lens.fov=rad_to_deg(2*atan(.464*maxf(1,menus.size.y/720.0)))
		else: lens.fov=40
		hud.queue_redraw()
