class_name Menus
extends Control

const PAPER=Color("fff8dd")
const GOLD=Color("ffca43")
const GREEN=Color("261508")
const FAINT=Color("bedfd5")
const BADGE=preload("res://assets/badge.svg")
var main
var profile
var state=""
const Styles=preload("res://data/wardrobe.gd")
var draft={}
var shop=0
var entry_level=0
var salvage_origin=""
var crate_index=-1
var crate_revision=[]
var crate_target=-1
var crate_slot=-1
var crate_vitals=[]
const Salvage=preload("res://scripts/ui/salvage.gd")
var room=preload("res://scripts/ui/gear_room.gd").new()
var bench=preload("res://scripts/ui/crafting.gd").new()
var mastery_page=0
var workshop_origin="Treehouse"
var preview_gun="Sling"
var frame
var first
var selected="Red"
var feedback=""
var help
var title_font=FontVariation.new()
var heavy=FontVariation.new()
var inspecting=false
var inspected=""
var rotating=false
var scrolls={}
var swipe=preload("res://scripts/ui/list_swipe.gd").new()
var offsets={}

func _ready():
	title_font.base_font=ThemeDB.fallback_font
	title_font.variation_embolden=1.35
	title_font.variation_transform=Transform2D(Vector2(.91,0),Vector2(-.091,1),Vector2.ZERO)
	heavy.base_font=ThemeDB.fallback_font
	heavy.variation_embolden=.84
	resized.connect(func():
		if state!="": refresh.call_deferred()
	)

func style(color,border=Color.TRANSPARENT):
	var box=StyleBoxFlat.new()
	box.bg_color=color
	box.border_color=border
	box.set_border_width_all(1)
	box.set_corner_radius_all(14)
	if color.a>0:
		box.shadow_color=Color("120c07a9")
		box.shadow_size=3
		box.shadow_offset=Vector2(0,3)
	box.content_margin_left=16
	box.content_margin_right=16
	return box

func place(node,x,y,w,h,parent=null):
	(parent if parent else frame).add_child(node)
	node.position=Vector2(x,y)
	node.size=Vector2(w,h)
	return node

func panel(x,y,w,h,col=Color("102c30f9")):
	var bg=Panel.new()
	var plate=style(col,Color("dea754e0"))
	if w<15 or h<15:
		plate.shadow_size=0
		plate.set_border_width_all(0)
	elif w>=1100 and h>=600:
		plate.set_border_width_all(4)
		plate.set_corner_radius_all(31)
		plate.border_color=Color("d59946")
		plate.shadow_size=9
	bg.add_theme_stylebox_override("panel",plate)
	return place(bg,x,y,w,h)

func label(line,x,y,w,px=18,col=PAPER,font=null,align=0):
	var l=Label.new()
	l.text=line
	l.horizontal_alignment=align
	l.add_theme_color_override("font_color",col)
	l.add_theme_font_size_override("font_size",px)
	if font: l.add_theme_font_override("font",font)
	l.mouse_filter=MOUSE_FILTER_IGNORE
	return place(l,x,y,w,px*1.45)

func button(line,x,y,w,callback:Callable,accent=false,h=50):
	var btn=Button.new()
	configure(btn,line,callback,accent)
	return place(btn,x,y,w,h)

func configure(btn,line,callback,accent=false):
	btn.text=line
	btn.add_theme_font_override("font",heavy)
	btn.add_theme_font_size_override("font_size",16)
	var normal=style(GOLD if accent else Color("11655e"),Color("ffe995" if accent else "6dbeb1"))
	normal.border_width_top=2
	normal.border_width_bottom=3
	normal.shadow_color=Color("8d471dcc" if accent else "031618cc")
	normal.shadow_size=2
	normal.shadow_offset=Vector2(0,2)
	btn.add_theme_stylebox_override("normal",normal)
	btn.add_theme_stylebox_override("hover",style(Color("ffe879") if accent else Color("187b73"),GOLD))
	btn.add_theme_stylebox_override("pressed",style(Color("ffa129") if accent else Color("103938")))
	btn.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,PAPER))
	for k in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
		btn.add_theme_color_override(k,GREEN if accent else PAPER)
	btn.pressed.connect(func():
		if not btn.is_inside_tree() or btn.is_queued_for_deletion(): return
		main.sfx.play("click")
		callback.call()
	)
	if not first: first=btn

func badge(x,y,side):
	var icon=TextureRect.new()
	icon.texture=BADGE
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	place(icon,x,y,side,side)

func change(page):
	if page=="Storage" and state!="Storage":
		room.tab=0
		offsets["Storagehome"]=0
		offsets["Storageaway"]=0
	if page=="Wardrobe": draft=profile.data.style.duplicate()
	elif state=="Wardrobe": main.dress(profile.data.style)
	if page=="Crafting" and state!="Crafting":
		bench.origin=state
		bench.amount=1
	if page=="Workshop" and state not in ["Workshop","Blueprints"]:
		workshop_origin=state
		preview_gun=main.primary()
	if page=="Settings" and state in ["Title","Treehouse","Extraction"]: main.previous=state
	if page=="Contracts" and state in ["Treehouse","Walk"]: rotating=false
	for key in scrolls: offsets[state+key]=scrolls[key].scroll_vertical
	scrolls={}
	if page!=state: feedback=""
	state=page
	main.mode(page)
	refresh()

func refresh():
	swipe.clear()
	if not is_inside_tree(): return
	if frame:
		remove_child(frame)
		frame.queue_free()
		frame=null
	first=null
	help=null
	scrolls={}
	if state in ["","Walk"]: return
	frame=Control.new()
	add_child(frame)
	frame.position=(size-Vector2(1280,720))*.5
	frame.size=Vector2(1280,720)
	var bg=TextureRect.new()
	var tex=GradientTexture2D.new()
	tex.gradient=Gradient.new()
	tex.gradient.colors=PackedColorArray([Color("081c16ff"),Color("081c16eb"),Color("081c1600")])
	tex.gradient.offsets=PackedFloat32Array([0,.24,.76])
	bg.texture=tex
	bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	bg.mouse_filter=MOUSE_FILTER_IGNORE
	bg.visible=state not in ["Title","Treehouse","Wardrobe"]
	place(bg,-frame.position.x,-frame.position.y,size.x,size.y)
	if state=="Splash":
		panel(-frame.position.x,-frame.position.y,size.x,size.y,Color("091e2b"))
		var cover=TextureRect.new()
		cover.texture=preload("res://assets/acorn-outlaws.webp")
		cover.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		cover.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cover.mouse_filter=Control.MOUSE_FILTER_IGNORE
		place(cover,-frame.position.x,-frame.position.y,size.x,size.y)
		return
	elif state=="Title":
		choose_mode()
	elif state=="Extraction":
		illustration(preload("res://assets/outpost.webp"))
		start_page()
	elif state=="Treehouse":
		lobby()
	elif state=="Wardrobe":
		wardrobe()
	else:
		panel(50,36,1180,648)
		badge(80,63,44)
		var heading=label("GEAR ROOM" if state=="Storage" else state.to_upper(),141,58,600,35,GOLD,title_font)
		heading.add_theme_color_override("font_outline_color",Color("27130b"))
		heading.add_theme_constant_override("outline_size",7)
		label("%d XP     /     %d ACORNS"%[profile.data.xp,profile.data.coins],806,72,382,17,GOLD,heavy,2)
		panel(80,122,1116,2,GOLD.darkened(.58))
		match state:
			"How to play": guide()
			"Field tips": field_tips()
			"Combat tips": combat_tips()
			"Deploy": deployment()
			"Blueprints": preload("res://scripts/ui/workshop.gd").plans(self)
			"Crafting": bench.draw_page(self)
			"Mastery": preload("res://scripts/ui/mastery.gd").draw_page(self)
			"Workshop": preload("res://scripts/ui/workshop.gd").draw_page(self)
			"Storage": room.draw_page(self)
			"Lockers": Profile.Lockers.page(self)
			"Gear": field_gear()
			"Pack","Trading post": inventory()
			"Salvage": Salvage.page(self)
			"Crate": Salvage.network_page(self)
			"Operators": operators()
			"Skills","Contracts": progress()
			"Construction": construction()
			"Trader jobs","Winter stores": Profile.Winter.page(self,state=="Winter stores")
			"Trophies": trophy_room()
			"Settings": settings()
			"Paused": pause_menu()
			"Story Mode": Harvest.briefing(self)
			"Results": results()
		if state!="Results" and (state!="Crate" or crate_target>=0): button("‹   Leave" if state in ["Salvage","Crate"] else "‹   Back",80,606,146,main.back)
		if state!="Storage": label(feedback,244,617,630,16,GOLD,heavy)
	if profile.save_error: label("Save failed   •   Check disk space",835,14,385,16,Color("ff825f"),heavy,2)
	if first and not Input.get_connected_joypads().is_empty(): first.grab_focus()
	if not scrolls.is_empty(): return
	frame.modulate.a=.88
	frame.create_tween().tween_property(frame,"modulate:a",1.0,.14)

func display_text(line,x,y,w,px,color):
	for i in 2:
		var l=label(line,x,y+8*(1-i),w,px,color if i else Color("9c4215"),title_font,1)
		l.add_theme_color_override("font_outline_color",Color("25100a"))
		l.add_theme_constant_override("outline_size",14 if i==0 else 10)

func big_button(line,x,y,w,h,callback,primary=false):
	var btn=button(line,x,y,w,callback,primary,h)
	btn.add_theme_font_size_override("font_size",32 if primary else 22)
	for key in ["normal","hover","pressed","focus"]:
		var face=btn.get_theme_stylebox(key)
		face.set_corner_radius_all(22)
		face.set_border_width_all(4)
		if key=="focus": continue
		face.shadow_color=Color("261508")
		face.shadow_size=2
		face.shadow_offset=Vector2(0,3 if key=="pressed" else 7)
		face.border_width_bottom=7
		face.border_color=Color("e78b14" if primary else "0a382c")
	return btn

const Harvest=preload("res://scripts/game/harvest.gd")
var chapter=0

func story_menu():
	if state=="Results": main.return_home()
	select_chapter(mini(6,profile.data.stats.harvest))

func select_chapter(i):
	chapter=i
	change("Story Mode")

func illustration(texture):
	var art=TextureRect.new()
	art.texture=texture
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.mouse_filter=MOUSE_FILTER_IGNORE
	place(art,-frame.position.x,-frame.position.y,size.x,size.y)
	return art

func beta_report():
	var reporter=JavaScriptBridge.get_interface("OakFeedback")
	if not reporter: return
	var context=state
	if main.match_active:
		context=("Extraction" if main.raid.evacuation else "Last Team Standing")+" / "+str(main.squad.state.mode)
		if main.squad.finished(): context+=" / Results"
		else: context+=" / Online games continue while reporting" if main.squad.state.mode not in ["solo","hard"] else " / Paused"
	elif main.raid:
		context=("Story" if main.raid.story else "Extraction")+" / "+main.raid.location+" / "+state
	if main.raid: context+=" / "+RaidClock.stamp(main.raid.clock.elapsed)
	if main.profile.save_error: context+=" / Save failed"
	reporter.open(context)

func choose_mode():
	var art=illustration(preload("res://assets/modes.webp"))
	# Preserve the entire logo and both characters on tall tablets.
	if size.y>size.x*.62:
		art.position.y+=(size.y-size.x*.62)*.5
		art.size.y=size.x*.62
	for i in 2:
		var choice=preload("res://scripts/ui/mode_card.gd").new()
		choice.setup(i==0,title_font,heavy)
		place(choice,art.position.x+i*size.x*.5,art.position.y,size.x*.5,art.size.y)
		choice.pressed.connect(open_mode.bind(i))
		choice.name="Battle" if i==0 else "Extraction"
		if i==0: first=choice
	if OS.has_feature("web"): button("Beta 0.2  •  Feedback",40-frame.position.x,24-frame.position.y,264,beta_report)
	button("Settings",1094+frame.position.x,24-frame.position.y,146,change.bind("Settings"))
	if not OS.has_feature("web") and not main.controls.mobile:
		button("Quit",40-frame.position.x,24-frame.position.y,106,main.quit_game)
	if feedback: label(feedback,300,312,680,20,GOLD,heavy,1)

func open_mode(index):
	main.sfx.play("click")
	if index==1: change("Extraction")
	elif main.squad.bridge: main.squad.patrol()
	else:
		feedback="Open the web game to play Last Team Standing"
		refresh()

func start_page():
	button("‹   Modes",60,39,143,change.bind("Title"))
	button("Settings",1050+frame.position.x,39,170,change.bind("Settings"))
	display_text("EXTRACTION",35,95,580,66,PAPER)
	display_text("SHOOTER",35,161,580,76,Color("bbf344"))
	button("Quick raid   •   10 min",73,285,244,toggle_mode.bind(true),profile.data.quick,55).add_theme_font_size_override("font_size",18)
	button("Full raid   •   30 min",329,285,244,toggle_mode.bind(false),not profile.data.quick,55).add_theme_font_size_override("font_size",18)
	var kit="Free starter kit" if profile.data.kit.is_empty() else "Review your packed gear"
	if profile.relaxed_enabled(main.controls.mobile): kit+="   •   Relaxed solo"
	label(kit,73,351,500,17,PAPER,heavy,1)
	first=big_button("PLAY OAKWOOD    ›",73,391,500,79,play_from_title,true)
	big_button("Treehouse",73,498,244,55,change.bind("Treehouse"))
	big_button("How to play",329,498,244,55,change.bind("How to play"))
	big_button("Story Mode",73,569,244,55,story_menu)
	button("Difficulty   •   "+difficulty(),73,641,244,toggle_easy,false,52)
	if OS.has_feature("web") or "--test-profile" in OS.get_cmdline_user_args():
		big_button("Online squad",329,569,244,55,main.squad.lobby)
		button("Acorn Adventures",329,641,244,main.squad.adventure,false,52)
	if feedback: label(feedback,63,249,551,17,GOLD,heavy,1)

func difficulty():
	return "Easy" if profile.data.easy else "Standard"

func toggle_mode(quick):
	if profile.data.quick!=quick: toggle_preference("quick")

func toggle_easy():
	toggle_preference("easy")

func toggle_preference(key):
	# Standing uses a disposable kit. Keep this preference for future games
	# without ever writing the kit to the player's save.
	var saved=main.profile if key=="sound_cues" else profile
	saved.data[key]=not saved.data[key]
	if not saved.save():
		saved.data[key]=not saved.data[key]
		feedback="Could not save settings"
	else:
		profile.data[key]=saved.data[key]
		feedback=""
	refresh()

func play_from_title():
	if profile.data.kit.is_empty(): main.deploy()
	else: change("Deploy")

func guide():
	var touch=main.controls.mobile
	var rows=[
		["Move & look","Left stick to move. Swipe to turn. Double-tap right to dive while moving." if touch else "Move with WASD and turn with the mouse."],
		["Collect supplies","Open the first crate with Use. Choose what to take." if touch else "Press E at the first crate. Choose what to take."],
		["Fight & climb","Drag Fire to shoot. Hold Jump and push into walls or trees." if touch else "Right click to aim, left click to fire. Hold W and Space to climb walls or trees."],
		["Keep valuables","Tap Gear → Full pack and move rare items into your secure pouch." if touch else "Press Tab → Full pack and move rare items into your secure pouch."],
		["Escape","Follow the mint diamond. Call the bird and stay in the ring for 30 seconds."]]
	if profile.data.easy:
		rows[1][1]="Tap Use at a crate. Inspect and choose each supply."
		rows[4][1]="Follow the arrow. Call the bird and stay in the ring for 30 seconds."
	for i in rows.size():
		var y=151+i*85
		label(str(i+1)+"   "+rows[i][0],86,y,302,23,GOLD,heavy)
		label(rows[i][1],393,y+3,787,19,PAPER)
	button("Combat tips   ›",338,606,261,change.bind("Combat tips"))
	button("Parkour & loot   ›",626,606,248,change.bind("Field tips"))
	button("Play Oakwood    ›",897,606,292,play_from_title,true)

func field_tips():
	var rows=[
		["Grapple","Aim high at bark. Press Jump to hook, steer, then Jump to let go."],
		["Hide & strike","Crouch in red berries. Sneak behind unaware foes and use the axe."],
		["Goldleaf leap","Climb the tree to the right of spawn. Jump from the gold arrows."],
		["Cross a wall","Sprint and jump alongside a wall. Jump again to kick away."],
		["Move & fight","Sprint and crouch to slide. Aim from a crouch behind low cover to peek."],
		["Village vault","Get a market key (K). Follow V down the ramp, past the alarm chest."],
		["Build a weapon","Extract a plan in your pack. Open Workshop → Weapon blueprints."]]
	for i in rows.size():
		var y=144+i*63
		label(rows[i][0],86,y,302,22,GOLD,heavy)
		label(rows[i][1],393,y+3,787,18,PAPER)
	button("Play Oakwood    ›",897,606,292,play_from_title,true)

func lobby():
	# Live character between the kit and the next objective.
	var d=profile.data
	var gun=main.primary()
	var ammo=Catalog.GUNS[gun].ammo
	var rounds=d.kit.get(ammo,30 if gun=="Sling" else 0)
	var ready=big_button("PREPARE RAID    ›",871,566,357,86,change.bind("Deploy"),true)
	ready.add_theme_font_size_override("font_size",27)
	panel(48,33,1184,82)
	badge(64,47,54)
	label("TREEHOUSE",130,53,217,25,GOLD,title_font)
	for i in 4:
		var key=["Storage","Trading post","Contracts","Construction"][i]
		button(["Gear room","Traders","Missions","Upgrades"][i],331+146*i,46,137,change.bind(key),false,55).add_theme_font_size_override("font_size",17 if i==0 else 19)
	label("%d acorns"%d.coins,921,57,155,19,GOLD,heavy,1)
	button("Settings",1084,46,133,change.bind("Settings"),false,55)
	panel(53,151,334,164)
	label(d.species+" squirrel",76,167,290,26,PAPER,heavy)
	label("%d XP    •    %d escapes"%[d.xp,d.stats.escapes],77,210,290,18,FAINT)
	button("Species",74,251,138,change.bind("Operators"),false,47)
	button("Skills   +%d"%profile.points(),224,251,143,change.bind("Skills"),false,47)
	panel(53,339,334,221)
	label("YOUR LOADOUT",76,356,285,18,GOLD,heavy)
	label(Catalog.title(gun),76,391,298,17 if Catalog.title(gun).length()>21 else 21,PAPER,heavy)
	label("%d %s   •   %d pouch slots"%[rounds,Catalog.title(ammo).to_lower(),d.pouch],76,431,299,17,FAINT if rounds else Color("ff9465"))
	button("Edit gear",74,481,132,change.bind("Storage"),false,57)
	button("Workshop",216,481,150,change.bind("Workshop"),false,57)
	button("‹   Main menu",53,596,161,change.bind("Title"),false,57)
	button("Walk deck",224,596,163,change.bind("Walk"),false,57).add_theme_font_size_override("font_size",19)
	button("Wardrobe",524,592,232,change.bind("Wardrobe"),false,55)
	button("Winter stores",429,509,197,change.bind("Winter stores"),true,52)
	button("Trader jobs",634,509,197,change.bind("Trader jobs"),false,52)
	var inspect=place(Control.new(),395,135,463,364)
	inspect.mouse_default_cursor_shape=Control.CURSOR_DRAG
	inspect.gui_input.connect(rotate_operator)
	label("Drag to rotate",488,653,305,17,PAPER,heavy,1).add_theme_constant_override("outline_size",6)
	for job in Catalog.CONTRACTS:
		if job in d.claimed: continue
		var c=Catalog.CONTRACTS[job]
		var count=min(d.stats[c[0]],c[1])
		panel(872,151,355,177)
		label(job,895,166,300,23,GOLD,heavy)
		var task={"kills":"Defeat enemies","escapes":"Extract safely","explored":"Discover locations","night":"Survive nightfall","queens":"Defeat the Queen"}
		label("%s     %d / %d"%[task[c[0]],count,c[1]],895,205,317,18,PAPER)
		button("Reward ready    ›" if count==c[1] else "View missions    ›",893,251,313,open_missions,count==c[1],57)
		break
	panel(872,343,355,202)
	button("Buddy   /   "+d.pet,887,354,325,cycle_pet,false,43)
	button("Crafting    ›",887,404,325,change.bind("Crafting"),true,47)
	label(difficulty()+("    •    10 minutes" if d.quick else "    •    30 minutes"),896,457,314,19,PAPER,heavy)
	label("Free starter kit" if d.kit.is_empty() else "%d packed stacks at risk"%d.kit.size(),896,497,313,18,FAINT)

func cycle_pet():
	var d=profile.data
	d.pet=Profile.PETS[(Profile.PETS.find(d.pet)+1)%Profile.PETS.size()]
	main.set_companion()
	profile.save()
	refresh()

func open_missions():
	rotating=false
	change("Contracts")

func rotate_operator(event):
	if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventScreenDrag or (event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT):
		main.portrait.rotation.y+=event.relative.x*.011

func choose_entry(level):
	entry_level=level
	refresh()

func deployment():
	var d=profile.data
	label("OAKWOOD",83,146,330,39,GOLD,title_font)
	button("Quick  •  10 min" if d.quick else "Full  •  30 min",452,150,278,toggle_mode.bind(not d.quick))
	label("Easy    •    Select loot    •    Half damage    •    Health recovery" if d.easy else "Standard    •    Manual loot    •    8 rivals",85,211,686,21,PAPER,heavy)
	label("STARTING LEVEL",85,256,650,17,GOLD,heavy)
	var levels=preload("res://scripts/world/levels.gd")
	for i in 3:
		button(levels.LABEL[i],85+i*222,285,211,choose_entry.bind(i),i==entry_level,61)
	label(["Gold lifts go up. Blue lifts go underground.","Hunt the Sun plume at Crown Market. Green lifts go down.","Hunt the Star crystal at Heartstone. Green lifts go up."][entry_level],85,356,675,18,PAPER)
	label("Dusk at 7:00    •    Queen at 7:30    •    Dark at 8:30" if d.quick else "Dusk at 24 min    •    Ant Queen at 25 min    •    Dark at 27 min",85,394,700,18,FAINT)
	label("Call a bird on the floor. Defend the ring for 30 seconds." if d.easy else "Today’s patrol   /   "+Profile.Winter.CLIMATES[d.winter.raids%8]+"   •   Check map for exits.",85,444,680,19,GOLD,heavy)
	label("Leaf glider included. Hold Jump while falling to glide." if d.quick else "Slingshot, hatchet, 30 pebbles, a small pack and a dressing.",85,494,680,18)
	panel(769,157,422,395,Color("17483c"))
	label("Gear at risk",794,175,369,24,GOLD,heavy)
	label("%.1f / %d kg     •     %d pouch slots"%[Catalog.mass(d.kit),profile.capacity(d.kit),d.pouch],794,220,372,18,PAPER)
	if d.kit.is_empty():
		label("Free kit only",795,295,372,22,PAPER,heavy)
		label("Your storage stays safe.",795,341,372,18,FAINT)
	else:
		var stack=list_box("risk",792,268,376,257)
		for id in d.kit:
			var item=label("%s   ×%d"%[Catalog.title(id),d.kit[id]],0,0,349,18,Catalog.color(id),heavy)
			item.reparent(stack,false)
			item.custom_minimum_size.y=35
	button("Difficulty   •   "+difficulty(),317,604,274,toggle_easy)
	button("Gear room",700,604,206,change.bind("Storage"))
	button("DEPLOY    ›",921,604,272,main.deploy.bind(entry_level),true)

func list_box(key,x,y,width,height):
	var sc=ScrollContainer.new()
	sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	place(sc,x,y,width,height)
	var stack=VBoxContainer.new()
	sc.add_child(stack)
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",5)
	scrolls[key]=sc
	var saved=offsets.get(state+key,0)
	if saved>0:
		stack.resized.connect(func(): sc.set_deferred("scroll_vertical",saved),CONNECT_ONE_SHOT)
	return stack

func row(stack,src,id,line,callback):
	var btn=ItemButton.new()
	btn.item=id
	btn.origin=src
	btn.transfer=callback
	configure(btn,"      "+line,callback)
	btn.alignment=HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size.y=46
	btn.add_theme_font_size_override("font_size",15)
	if id:
		btn.add_theme_color_override("font_color",Catalog.color(id))
		btn.tooltip_text=description(id)
		btn.mouse_entered.connect(func(): if help: help.text=description(id))
		btn.focus_entered.connect(func(): if help: help.text=description(id))
	stack.add_child(btn)

func description(id):
	var info=Catalog.ITEMS[id]
	var line=Catalog.title(id)+"   /   %.2f kg   •   "%info[0]+info[3]
	if id in Catalog.GUNS:
		var gear=profile.bag if profile.active else profile.data.kit
		var w=Catalog.weapon_stats(id,gear,profile.data.skills.Combat,profile.data.mastery)
		line="%s    /    %d×%d damage    •    %.1f shots/s    •    %d %s"%[w.name,w.damage,w.pellets,1.0/w.delay,w.mag,Catalog.title(w.ammo)]
		if state in ["Pack","Salvage"]:
			var held=Catalog.weapon_stats(main.raid.player.weapon,gear,profile.data.skills.Combat,profile.data.mastery)
			line+="    /    %+d damage vs held"%(w.damage*w.pellets-held.damage*held.pellets)
	return Catalog.tier(id)+"   •   "+line

func inventory():
	var trading=state=="Trading post"
	var raid=state=="Pack"
	var left=profile.bag if raid else profile.data.stash
	var right=profile.secure if raid else profile.data.kit
	if trading:
		for i in 6:
			button(Catalog.SHOPS.keys()[i],81+i*186,141,179,select_shop.bind(i),shop==i,45)
		panel(965,204,230,335,Color("194b42"))
		preload("res://scripts/art/cast.gd").portrait(self,Catalog.SHOPS.keys()[shop],970,209,220,325)
	else:
		button("Quick gear",81,139,184,change.bind("Gear"),true,48)
		if main.match_active and main.raid.field:
			label("Pack full? Swap a find at a crate.",284,150,550,17,FAINT)
			label("Finds     %d  /  %d stacks"%[main.squad.my_unit.bag.size(),main.raid.case_capacity()],878,147,310,18,GOLD,heavy,2)
		else:
			label("Tap or drag a stack to move it.",284,150,550,17,FAINT)
			label("Load     %.1f  /  %d kg"%[Catalog.mass(left),profile.capacity(left)],878,147,310,18,GOLD,heavy,2)
	label("SELL   /   STORAGE" if trading else "FIELD PACK",82,204,500,19,PAPER,heavy)
	var buy_x=559 if trading else 651
	label("BUY   /   SUPPLIES" if trading else "SECURE POUCH   %d / %d"%[right.size(),profile.data.pouch],buy_x+1,204,390 if trading else 538,19,PAPER,heavy)
	var a=list_box("a",81,245,458 if trading else 544,294)
	var b=list_box("b",buy_x,245,386 if trading else 544,294)
	for id in Salvage.ordered(left):
		var count=left[id]
		var line=(id if raid and Catalog.title(id).length()>19 else Catalog.title(id))+"   ×"+str(count)
		if trading:
			var n=min(count,profile.bundle(id))
			line+="    /   Sell %d for %d"%[n,max(1,int(Catalog.ITEMS[id][1]*.5))*n]
			row(a,left,id,line,sell.bind(id))
		else:
			var group=HBoxContainer.new()
			a.add_child(group)
			row(group,left,id,line+("   •   Held" if id==main.raid.player.weapon else ("   •   Worn +18 kg" if id=="Pack" else "")),transfer.bind(left,right,id,1))
			group.get_child(0).size_flags_horizontal=Control.SIZE_EXPAND_FILL
			if id in Catalog.GUNS or id in Catalog.MEDS or (id=="Bark plate" and main.raid.player.can_plate()):
				var act=Button.new()
				configure(act,"Fit" if id=="Bark plate" else ("Use" if id in Catalog.MEDS else "Equip"),use_item.bind(id))
				group.add_child(act)
			if Catalog.ITEMS[id][1]>0 and not main.match_active:
				var discard=Button.new()
				configure(discard,"Drop",drop_item.bind(id))
				group.add_child(discard)
	if trading:
		for id in Catalog.SHOPS.values()[shop]:
			if id=="Pouch upgrade": row(b,right,null,"Pouch slot +1   /   100 acorns",buy.bind(id))
			else:
				var n=profile.bundle(id)
				row(b,right,id,Catalog.title(id)+"   ×%d      /   %d acorns"%[n,Catalog.ITEMS[id][1]*n],buy.bind(id))
	else:
		for id in Salvage.ordered(right): row(b,right,id,Catalog.title(id)+"   ×"+str(right[id])+"       ‹",transfer.bind(right,left,id,right[id]))
	if not a.get_child_count(): label("Empty storage",97,268,420,17,FAINT)
	if not b.get_child_count(): label("No items packed",666,268,400,17,FAINT)
	help=label("One item per pouch slot. Issued gear and blueprints stay in your pack." if raid else "Weapons load automatically. Armour, parts and packs activate when carried.",84,554,1100,16,FAINT)
	if raid and not main.match_active:
		button("Repair   /   1 scrap",674,606,227,field_repair)
		if main.raid.rescue: button("Escape leaf",462,606,192,escape_leaf)
	if raid and main.raid.near:
		button("Inspect nearby   ›",915,606,275,Salvage.inspect_loot.bind(self),true)
	if trading:
		button("Gear room",873,606,153,change.bind("Storage"))
		button("Workshop",1040,606,155,change.bind("Workshop"))

func cycle_preview(direction):
	var ids=Catalog.GUNS.keys()
	preview_gun=ids[posmod(ids.find(preview_gun)+direction,ids.size())]
	feedback=""
	change(state)

func materials_shop():
	shop=Catalog.SHOPS.keys().find("Rusty Red")
	change("Trading post")

func modify(id,action):
	feedback=profile.workshop(id,action)
	if feedback=="":
		feedback=(Catalog.title(Catalog.PLANS[id].gun) if id in Catalog.PLANS else id)+{"craft":" crafted into storage","pack":" fitted to raid kit","remove":" returned to storage"}[action]
		main.sfx.play("loot")
	change(state)

func transfer(src,dst,id,count):
	if profile.move_item(src,dst,id,count):
		feedback="Moved   •   "+Catalog.title(id)
		if state=="Pack":
			main.raid.player.sync()
		else: profile.save()
	elif id in Catalog.PLANS: feedback="Blueprints must travel in the field pack"
	else: feedback="Check weight, pouch space or issued gear"
	change(state)

func use_item(id):
	var player=main.raid.player
	if player.busy>0: return
	if id=="Bark plate":
		if not player.fit_plate(): return
	elif id in Catalog.GUNS: player.select(id)
	else: player.heal(id)
	change("")

func drop_item(id):
	var items={}
	if profile.move_item(profile.bag,items,id):
		main.raid.forest.cache(main.raid.player.position,items,"Dropped kit",true)
		main.raid.player.sync()
		feedback="Dropped "+id
	else: feedback="Reduce pack weight first"
	change(state)

func select_shop(i):
	shop=i
	feedback=""
	change(state)

func buy(id):
	feedback="Purchased   •   "+id if profile.buy(id) else "Insufficient funds or maximum level"
	if id=="Pouch upgrade" and feedback.begins_with("Purchased"): main.home_scene()
	change(state)

func sell(id):
	feedback="Sold   •   "+id if profile.sell(id) else "Cannot sell"
	change(state)

func operators():
	for i in 5:
		var id=Catalog.SPECIES.keys()[i]
		var cfg=Catalog.SPECIES[id]
		var unlocked=id in profile.data.unlocked
		var y=158+i*83
		label(id.to_upper(),87,y,220,24,GOLD,heavy)
		label(cfg[5],272,y+3,311,18)
		label("%d HP   /   %d kg   /   %d STA"%[cfg[4],cfg[0],cfg[3]],573,y+4,342,17,FAINT)
		button(("Selected" if id==profile.data.species else "Select") if unlocked else "%d escapes + 100 acorns"%cfg[6],903,y-5,284,choose.bind(id),id==profile.data.species)
	label("Successful extractions     /     "+str(profile.data.stats.escapes),824,615,346,18,GOLD)

func choose(id):
	var d=profile.data
	if id not in d.unlocked:
		if d.coins<100 or d.stats.escapes<Catalog.SPECIES[id][6]:
			feedback="Requires escapes and acorns"
			change(state)
			return
		d.coins-=100
		d.unlocked.append(id)
	d.species=id
	profile.save()
	main.home_scene()
	feedback="Selected "+id
	change(state)

func progress():
	var skills=state=="Skills"
	var d=profile.data
	if not skills:
		profile.update_jobs()
		button("Trader jobs",720,606,207,change.bind("Trader jobs"))
		button("Permanent" if rotating else "Daily  /  Weekly",942,606,247,switch_jobs)
		if rotating:
			for i in 2:
				var job=Assignments.JOBS.keys()[i]
				var spec=Assignments.JOBS[job]
				var y=172+i*124
				label(("DAILY" if i==0 else "WEEKLY")+"     /     "+job,87,y,490,22,GOLD,heavy)
				label("%s   %d / %d     •     %d acorns, 25 XP and %s"%[spec[0].capitalize(),Assignments.count(d,job),spec[1],spec[2],spec[4]],87,y+44,789,17)
				if d.periods[job].paid: label("Claimed",966,y,150,19,FAINT)
				else: button("Claim reward",934,y,246,claim.bind(job),Assignments.count(d,job)>=spec[1])
			label("Daily at midnight UTC     /     Weekly on Monday",87,495,892,17,FAINT)
			return
	var entries=d.skills.keys() if skills else Catalog.CONTRACTS.keys()
	for i in entries.size():
		var id=entries[i]
		var y=165+i*80
		label(id,85,y,280,23,GOLD,heavy)
		if skills:
			label(["Tighter aim, faster reloads","Climbing, jumps and stamina","Resistance, healing and stealth","One extra kilogram per rank"][i],364,y+4,480,18)
			button("Train   /   %d of 5"%d.skills[id],939,y-4,247,train.bind(id))
		else:
			var c=Catalog.CONTRACTS[id]
			label("%s   %d / %d     •     %d acorns + 50 XP"%[c[0].capitalize(),d.stats[c[0]],c[1],c[2]],366,y+4,540,18)
			if id in d.claimed: label("Claimed",972,y,200,19,FAINT)
			else: button("Claim reward",934,y-4,246,claim.bind(id),d.stats[c[0]]>=c[1])
	if skills: label("100 XP per point   /   %d available"%profile.points(),799,616,385,18,GOLD)

func switch_jobs():
	rotating=not rotating
	feedback=""
	change(state)

func train(id):
	profile.train(id)
	change(state)

func claim(id):
	feedback="Reward banked" if profile.claim(id) else "Objective incomplete"
	change(state)

func construction():
	for i in Facilities.PLANS.size():
		var id=Facilities.PLANS.keys()[i]
		var plan=Facilities.PLANS[id]
		var y=144+i*89
		label(id.to_upper(),84,y,720,21,GOLD,heavy)
		label(plan[3],84,y+37,740,17)
		if id in profile.data.rooms: label("Built",983,y+15,190,19,FAINT,heavy)
		else: button("%d acorns  +  %d %s"%[plan[0],plan[2],plan[1]],870,y+9,325,construct.bind(id))
	button("Workshop",606,606,192,change.bind("Workshop"))
	label("Materials come from storage.",820,617,378,16,FAINT)

func construct(id):
	if profile.construct(id):
		main.home_scene()
		feedback=id+" built"
	else: feedback="Check stored materials and acorns"
	change(state)

func toggle_relaxed():
	# Save only the preference, even when using a temporary Standing kit.
	var previous=main.profile.data.relaxed_solo
	main.profile.data.relaxed_solo="off" if main.profile.relaxed_enabled(main.controls.mobile) else "on"
	if main.profile.save():
		profile.data.relaxed_solo=main.profile.data.relaxed_solo
		feedback=""
	else:
		main.profile.data.relaxed_solo=previous
		feedback="Could not save settings"
	refresh()

func settings():
	var options=profile.data.options
	var i=0
	for k in options:
		var x=91+568*(i%2)
		var y=155+int(i/2)*73
		label(k,x,y,210,22,PAPER,heavy)
		var value=str(options[k])
		if k in ["Shadows","Shake"]: value="On" if options[k] else "Off"
		button("−",x+238,y-5,60,option.bind(k,-1))
		label(value,x+307,y+2,92,21,GOLD,heavy,1)
		button("+",x+408,y-5,60,option.bind(k,1))
		i+=1
	button("Auto sprint   •   "+("On" if profile.data.auto_sprint else "Off"),659,369,221,toggle_preference.bind("auto_sprint"))
	button("Auto fire   •   "+("On" if profile.data.auto_fire else "Off"),891,369,236,toggle_preference.bind("auto_fire"))
	button("Visual sound cues   •   "+("On" if profile.data.sound_cues else "Off"),91,442,277,toggle_preference.bind("sound_cues"),profile.data.sound_cues)
	label("Icons around the crosshair show where sounds came from, even on mute.",390,455,798,17,FAINT)
	var relaxed=profile.relaxed_enabled(main.controls.mobile)
	button("Relaxed solo   •   "+("On" if relaxed else "Off"),91,503,277,toggle_relaxed,relaxed)
	label("Next solo game • Easier controls, gentler enemies, healing and navigation help.",390,516,823,17,FAINT)
	label("Set Assist to 0 to disable aim help. Auto fire requires a visible target while aiming. Explosives stay manual.",95,554,1090,17,FAINT)
	if main.adaptive: label("On slower devices, resolution, shadows and decoration adjust to your FPS target.",95,579,1090,17,FAINT)

func option(key,direction):
	var options=profile.data.options
	var step=10
	var lo=0
	var hi=100
	match key:
		"Shadows","Shake":
			step=1
			hi=1
		"FPS":
			step=30
			lo=30
			hi=60
		"Sensitivity": lo=10
		"Resolution": lo=50
	options[key]=clamp(options[key]+direction*step,lo,hi)
	main.apply_options()
	profile.save()
	change(state)

func toggle_touch():
	feedback="" if main.hud.layout.toggle_mode() else "Could not save controls"
	refresh()

func pause_menu():
	if OS.has_feature("web"): button("Report a bug",902,602,276,beta_report)
	button("Resume",82,168,298,main.back,true)
	button("Settings",82,232,298,change.bind("Settings"))
	button("Edit touch layout",82,296,298,change.bind("Layout"))
	if main.controls.mobile:
		button("Controls   •   "+("Simple" if main.hud.layout.simple else "Full"),82,360,298,toggle_touch)
	button("Leave match" if main.match_active else "Abandon raid",82,452,298,confirm_loss)
	label("ONLINE MATCH STAYS LIVE" if main.match_active and main.squad.state.get("mode","") in ["duo","versus","raid","coop"] else "FIELD MANUAL",475,160,450,25,GOLD,heavy)
	if main.controls.mobile:
		var tips=[
			"Push forward to sprint. Double-tap open space on the right to dive.",
			"Swipe to look. Tap AIM to zoom. Empty weapons reload automatically." if main.hud.layout.simple else "Swipe to look. Tap VIEW for camera distance and AIM to zoom.",
			"Hold the gold trigger to fire. Drag it to follow your target.",
			"SWAP draws the shown weapon. NEXT cycles. Tap the minimap for a map." if main.hud.layout.simple else "SWAP draws the shown weapon. NEXT cycles. SIDE changes shoulder.",
			"Hold JUMP to climb. In Quick raids, hold it while falling to glide.",
			"MORE reveals extra actions including VIEW, DUCK and DIVE." if main.hud.layout.simple else "Sprint + DUCK slides. DIVE evades. Aim from low cover to peek.",
			"Tap GEAR to fit armour or pin a grenade, snare or decoy.",
			"Stay inside the circle. Stand by your partner for 2s to revive." if main.match_active and not main.raid.evacuation else "Defend the beacon. Stand inside the ring when the bird arrives."
		]
		for i in tips.size(): label(tips[i],470,218+43*i,715,18)
		return
	for i in 8:
		label(["WASD   Move      Shift   Sprint      Ctrl   Crouch      Alt   Dive","Space   Jump   /   Hold forward + jump into walls or trees to climb","Aim high + Jump   Hook   •   Jump to release   •   C   Camera","LMB   Fire      RMB   Aim      R   Reload      Q   Swap shoulder","1–3   Weapons    V   Cycle    X   Swap    F   Hatchet    G   Decoy","E   Loot or call bird      H   Heal      Tab   Gear      M   Map","Z   Fit bark    4   Equipped item    B   Grenade    T   Trap    Sprint + crouch to slide","Stay inside the circle. Stand by your partner for 2s to revive." if main.match_active and not main.raid.evacuation else "A bird arrives 30 seconds after you call. Stay inside the ring."][i],476,221+42*i,710,17)

func confirm_loss():
	button("Leave match" if main.match_active else "Leave chapter" if main.raid.story else "Confirm loss of pack",82,516,298,main.abandon,true)

func results():
	if OS.has_feature("web"): button("Feedback",530,50,180,beta_report)
	var report=profile.report
	if report.has("chapter"):
		var i=report.chapter
		var won=report.reason=="Extracted"
		label(Harvest.TITLES[i].to_upper(),86,158,1100,41,GOLD,title_font)
		label(report.reason+"    /    "+RaidClock.stamp(report.time)+"    /    %d kills"%report.kills,86,239,1090,23,PAPER,heavy)
		var line=Harvest.ENDINGS[i] if won else "Your packed gear is safe. Retry this chapter with a fresh loan kit."
		place(preload("res://scripts/ui/harvest_panel.gd").new(i),86,303,240,164)
		panel(342,303,836,164,PAPER)
		var bubble=label(line,368,323,784,22,GREEN,heavy)
		bubble.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		bubble.size.y=125
		if report.has("reward"): label("First extraction   +50 acorns",86,482,1050,23,GOLD,heavy)
		if won and i==6:
			label("◆  OAKWOOD VETERAN    /    Veteran outfit, beret and gold weapon finish",86,526,1090,21,GOLD,heavy)
		button("Continue story" if won and i<6 else "Chapters" if won else "Retry briefing",86,601,360,story_menu,true)
		button("Treehouse",868,601,320,main.return_home)
		return
	label(report.reason.to_upper(),82,157,1000,46,GOLD,title_font)
	label("Time   %s         Kills   %d         XP   +%d"%[RaidClock.stamp(report.time),report.kills,report.xp],86,244,895,23)
	label("RETURNED TO STORAGE" if report.reason=="Extracted" else "POUCH RECOVERED   /   UNSECURED GEAR LOST",86,318,1000,18,FAINT,heavy)
	if report.has("bonus"): label("All three treasures   +%d acorns"%report.bonus,86,288,925,18,GOLD,heavy)
	var stacks=[]
	for line in report.get("gains",[]): stacks.append("Mastery   /   "+line)
	for id in Salvage.ordered(report.found): stacks.append(Catalog.tier(id)+"   •   "+Catalog.title(id)+" ×"+str(report.found[id]))
	label("Acorns returned   %d       /       Gear resale   %d       /       Vaults opened   %d"%[report.found.get("Acorns",0)+report.get("bonus",0),Salvage.value(report.found)-report.found.get("Acorns",0),report.get("vaults",0)],86,357,1060,20,GOLD,heavy)
	var list=list_box("haul",86,405,1094,169)
	if not stacks: stacks.append("No items recovered")
	for line in stacks:
		var item=Label.new()
		item.text=line
		item.add_theme_font_size_override("font_size",19)
		list.add_child(item)
	if not profile.save_error: button("Play again   •   Free kit",87,602,340,replay)
	button("Gear room",482,602,316,open_room)
	button("Return to treehouse    ›",838,602,354,main.return_home,true)

func open_room():
	if state!="Results": return
	main.return_home()
	change("Storage")

func replay():
	if state!="Results": return
	main.return_home()
	main.deploy()

func wardrobe():
	panel(52,43,1176,79)
	badge(78,58,47)
	label("WARDROBE",144,60,450,30,GOLD,title_font)
	label("Appearance only   •   "+profile.data.species+" squirrel",680,68,511,19,PAPER,heavy,2)
	panel(52,149,338,420)
	label("FUR COLOUR",76,170,286,19,GOLD,heavy)
	for i in Styles.COATS.size():
		var id=Styles.COATS.keys()[i]
		var x=73+i%2*151
		var y=215+64*(i/2)
		button("    "+id,x,y,142,try_style.bind("Coat",id),draft.Coat==id,54)
		var colour=Styles.COATS[id] if i else main.portrait.COATS[profile.data.species]
		panel(x+9,y+15,22,24,Color(colour)).mouse_filter=Control.MOUSE_FILTER_IGNORE
	label("MARKINGS",76,411,280,18,GOLD,heavy)
	for i in Styles.PATTERNS.size():
		var id=Styles.PATTERNS[i]
		button(id,73+i%2*151,446+57*(i/2),142,try_style.bind("Pattern",id),draft.Pattern==id)
	panel(886,149,342,420)
	label("FIELD OUTFIT",909,170,302,19,GOLD,heavy)
	var stats=profile.data.stats
	for i in Styles.SETS.size():
		var id=Styles.SETS.keys()[i]
		var rule=Styles.SETS[id]
		var locked=stats.get(rule[3],0)<rule[4]
		button(id+("   •   Preview" if locked else ""),906,209+51*i,300,try_style.bind("Outfit",id),draft.Outfit==id,46)
	var rule=Styles.SETS[draft.Outfit]
	var ready=Styles.unlocked(draft,stats)
	var goal={"harvest":"Story chapters","kills":"Defeat enemies","escapes":"Extract safely","queens":"Defeat the Queen"}
	var line="Available" if ready else "%s   %d / %d"%[goal[rule[3]],stats[rule[3]],rule[4]]
	label(line,898,519,320,17,PAPER,heavy,1)
	var turn=place(Control.new(),393,130,489,450)
	turn.gui_input.connect(rotate_operator)
	panel(52,591,1176,85)
	button("Cancel",72,607,146,main.back)
	button("Turn around",234,607,181,turn_around)
	label("Drag to rotate" if not feedback else feedback,430,620,426,17,PAPER,heavy,1)
	if ready: button("Save look",907,606,299,save_style,true,55)
	else: label("Preview only",907,615,299,20,GOLD,heavy,1)

func turn_around():
	main.portrait.rotation.y+=PI

func try_style(key,id):
	draft[key]=id
	feedback=""
	main.dress(draft)
	refresh()

func save_style():
	if not Styles.valid(draft,profile.data.stats): return
	var old=profile.data.style
	profile.data.style=draft.duplicate()
	if profile.save():
		change("Treehouse")
	else:
		profile.data.style=old
		feedback="Unable to save appearance"
		refresh()

func combat_tips():
	var lines=[
		["Quick reload","Tap Fire once as the white dot reaches green to finish reloading."],
		["Break an attack","During a wind-up, land a headshot, heavy blow or shell break."],
		["Dodge","Move and double-tap the right side to dive." if main.controls.mobile else "Press Alt while moving sideways to dive."],
		["Perfect dive","Dive sideways on the red warning or dodge just before impact."],
		["Counter","Your next shot or axe hit deals 35% extra damage for 2.5 seconds."],
		["Queen","Jump the shockwave. A dive will not protect you from the blast."],
		["Shotgun","The centre pellet flies straight. Aim to tighten the outer ring."]]
	for i in lines.size():
		label(lines[i][0],86,146+i*62,283,21,GOLD,heavy)
		label(lines[i][1],375,149+i*62,808,18,PAPER)

func winter_action(op,i):
	feedback=Profile.Winter.pay(profile,op,i)
	refresh()

func field_repair():
	var p=main.raid.player
	if p.weapon=="Sling" or p.wear[p.weapon]>=100: feedback="Weapon already in good condition"
	elif not profile.bag.has("Scrap"): feedback="Find one scrap"
	else:
		Catalog.add(profile.bag,"Scrap",-1)
		p.wear[p.weapon]=100.0
		feedback="Weapon repaired"
	refresh()

func escape_leaf():
	if not profile.bag.has("Breeze feather"):
		feedback="Find a Breeze feather and reach high ground"
		refresh()
		return
	var r=main.raid
	if r.player.position.y<9 or r.clock.beacon>=0 or r.player.hp<=0:
		feedback="Climb above 9m before calling a rescue"
		refresh()
		return
	Catalog.add(profile.bag,"Breeze feather",-1)
	change("")
	r.bird=preload("res://scenes/bird.tscn").instantiate()
	r.add_child(r.bird)
	r.clock.beacon=0
	r.end("Extracted")

func trophy_room():
	var d=profile.data
	label("Winter collection    /    "+str(d.winter.trophies.size())+" rare finds",88,148,640,24,GOLD,heavy)
	var case_list=list_box("awards",88,210,524,334)
	for item in d.winter.trophies:
		row(case_list,d.stash,item,"★   "+Catalog.title(item),func(): feedback=description(item); refresh())
	if not d.winter.trophies: label("Return with epic loot to fill your shelf.",89,222,495,18)
	label("Dismantle spare weapons",640,148,540,24,GOLD,heavy)
	var spares=list_box("spare",640,210,540,334)
	for id in d.stash:
		if id not in Catalog.GUNS or id=="Sling": continue
		row(spares,d.stash,id,Catalog.title(id)+" ×%d   ›   +%d scrap"%[d.stash[id],1+Catalog.ITEMS[id][2]],winter_action.bind("recycle",id))
	label("Tap a spare weapon to dismantle one copy.",640,549,549,17,FAINT)

# Both modes use the active scout's inventory. Selecting a utility only
# changes its shortcut. The ordinary combat input still handles placement.
func field_gear():
	var p=main.raid.player
	label("ARMOUR    %d     /     HEALTH    %d"%[p.armor,p.hp],84,145,692,22,PAPER,heavy)
	button("Full pack   ›",920,136,270,change.bind("Pack"),true,56)
	for i in 2:
		var id=Catalog.ARMOUR[i]
		var have=profile.bag.has(id)
		var on=have and not p.stowed_armour.has(id)
		gear_card(i,id,"Worn" if on else ("In pack" if have else "Not found"),"Take off" if on else "Equip",gear_action.bind(id),have)
	var plates=profile.bag.get("Bark plate",0)
	gear_card(2,"Bark plate","%d spare   •   +%d ARM"%[plates,p.bark],"Fit plate",gear_action.bind("Bark plate"),p.can_plate() and p.busy<=0)
	var hint="Equip an item to pin its button in simple controls." if main.controls.mobile else "Equip an item and press 4 to use it. B, T and G still work."
	label(hint,84,348,1090,19,FAINT,heavy)
	for i in 3:
		var key=p.QUICK_ITEMS.keys()[i]
		var amount=p.quick_count(key)
		var ready=p.quick_item==key
		gear_card(i+3,p.QUICK_ITEMS[key],"%d left%s"%[amount,"   •   Equipped" if ready else ""],"Unpin" if ready else "Equip",gear_action.bind(key),ready or amount>0)
	label("Guns, medicine and the secure pouch are in Full pack.",84,546,1060,18,FAINT)
	button("Resume",920,606,270,main.back,true)

func gear_card(slot,title,status,action,callback,enabled):
	var x=82+374*(slot%3)
	var y=206 if slot<3 else 389
	panel(x,y,360,124,Color("17474a") if enabled else Color("102326"))
	label(title,x+16,y+12,330,22,PAPER if enabled else FAINT,heavy)
	label(status,x+16,y+65,192,15,GOLD if enabled else FAINT,heavy)
	if enabled: button(action,x+207,y+49,139,callback,action!="Take off" and action!="Unpin",60)

func gear_action(id):
	var p=main.raid.player
	feedback=""
	if id in Catalog.ARMOUR:
		p.toggle_armour(id)
	elif id=="Bark plate":
		if p.fit_plate():
			change("")
			return
		feedback="Stand on clear ground to fit a plate."
	elif id==p.quick_item:
		p.quick_item=""
	elif p.quick_count(id)>0:
		p.quick_item=id
		change("")
		main.raid.message(p.QUICK_ITEMS[id]+" ready"+("" if main.controls.mobile else "   •   Press 4"))
		return
	refresh()
