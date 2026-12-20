class_name Menus
extends Control

const PAPER=Color("fff1ce")
const GOLD=Color("f7bf58")
const GREEN=Color("162a26")
const FAINT=Color("abc0ad")
const BADGE=preload("res://assets/badge.svg")
var main
var profile
var state=""
var shop=0
var frame
var first
var selected="Red"
var feedback=""
var help
var title_font=FontVariation.new()
var heavy=FontVariation.new()
var rotating=false
var scrolls={}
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
	box.set_corner_radius_all(4)
	box.content_margin_left=16
	box.content_margin_right=16
	return box

func place(node,x,y,w,h,parent=null):
	(parent if parent else frame).add_child(node)
	node.position=Vector2(x,y)
	node.size=Vector2(w,h)
	return node

func panel(x,y,w,h,col=Color("122421f5")):
	var bg=Panel.new()
	bg.add_theme_stylebox_override("panel",style(col,Color("aeae7836")))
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

func button(line,x,y,w,callback,accent=false,h=50):
	var btn=Button.new()
	configure(btn,line,callback,accent)
	return place(btn,x,y,w,h)

func configure(btn,line,callback,accent=false):
	btn.text=line
	btn.add_theme_font_override("font",heavy)
	btn.add_theme_font_size_override("font_size",16)
	btn.add_theme_stylebox_override("normal",style(GOLD if accent else Color("233934f7"),Color("95ae8344")))
	btn.add_theme_stylebox_override("hover",style(Color("ffd576") if accent else Color("435348"),GOLD))
	btn.add_theme_stylebox_override("pressed",style(Color("b17d38")))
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
	if page=="Settings" and state in ["Title","Treehouse"]: main.previous=state
	for key in scrolls: offsets[state+key]=scrolls[key].scroll_vertical
	scrolls={}
	if page!=state: feedback=""
	state=page
	main.mode(page)
	refresh()

func refresh():
	if not is_inside_tree(): return
	if frame:
		remove_child(frame)
		frame.queue_free()
	first=null
	help=null
	scrolls={}
	if state=="": return
	frame=Control.new()
	add_child(frame)
	frame.position=(size-Vector2(1280,720))*.5
	frame.size=Vector2(1280,720)
	var bg=TextureRect.new()
	var tex=GradientTexture2D.new()
	tex.gradient=Gradient.new()
	tex.gradient.colors=PackedColorArray([Color("091917ff"),Color("091917eb"),Color("09191700")])
	tex.gradient.offsets=PackedFloat32Array([0,.24,.76])
	bg.texture=tex
	bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	bg.mouse_filter=MOUSE_FILTER_IGNORE
	place(bg,-frame.position.x,-frame.position.y,size.x,size.y)
	if state=="Splash":
		panel(-frame.position.x,-frame.position.y,size.x,size.y,Color("10221e"))
		badge(590,235,100)
		label("B R E A K G O D    S T U D I O S",340,369,600,26,GOLD,heavy,1)
	elif state=="Title":
		badge(76,77,47)
		label("B R E A K G O D    /    S T U D I O S",133,93,400,14,GOLD,heavy)
		label("OPERATION",75,177,560,68,PAPER,title_font)
		label("ACORN",68,232,600,129,GOLD,title_font)
		label("O A K W O O D     •     O F F L I N E    P v E",80,418,530,15,PAPER,heavy)
		button("ENTER TREEHOUSE     ›",80,505,318,change.bind("Treehouse"),true,60)
		button("Settings",80,579,153,change.bind("Settings"))
		if OS.has_feature("web"): button("Play now",245,579,153,change.bind("Deploy"))
		else: button("Quit",245,579,153,main.quit_game)
	elif state=="Treehouse":
		badge(59,53,54)
		label("T R E E H O U S E    /    0"+str(profile.data.pouch-1),127,55,450,15,GOLD,heavy)
		label(profile.data.species+"  •  "+str(profile.data.xp)+" XP    /    "+str(profile.data.coins)+" acorns",126,80,420,18,PAPER,heavy)
		label("HEADQUARTERS",58,126,557,43,PAPER,title_font)
		var pages=["Deploy","Storage","Trading post","Operators","Skills","Contracts","Construction","Settings","Title"]
		var names=["PREPARE RAID     ›","Storage  /  Loadout","Trading post","Select operator","Skill tree    +"+str(profile.points()),"Mission board","Expand treehouse","Settings","Main menu"]
		for i in pages.size():
			var b=button(names[i],61,201+i*51,327,change.bind(pages[i]),i==0,43)
			b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	else:
		panel(50,36,1180,648)
		badge(80,63,44)
		label(state.to_upper(),141,58,600,35,PAPER,title_font)
		label("%d XP     /     %d ACORNS"%[profile.data.xp,profile.data.coins],806,72,382,17,GOLD,heavy,2)
		panel(80,122,1116,2,GOLD.darkened(.58))
		match state:
			"Deploy": deployment()
			"Storage","Pack","Trading post": inventory()
			"Operators": operators()
			"Skills","Contracts": progress()
			"Construction": construction()
			"Settings": settings()
			"Paused": pause_menu()
			"Results": results()
		if state!="Results": button("‹   Back",80,606,146,main.back)
		label(feedback,244,617,630,16,GOLD,heavy)
	if profile.save_error: label("Save failed   •   Check disk space",835,14,385,16,Color("ff825f"),heavy,2)
	if first and not Input.get_connected_joypads().is_empty(): first.grab_focus()
	frame.modulate.a=.64
	frame.create_tween().tween_property(frame,"modulate:a",1.0,.14)

func deployment():
	label("01     /     OAKWOOD",83,155,600,38,GOLD,heavy)
	label("Solo PvE     •     30 minutes     •     Rivals active",85,219,690,21)
	label("Loot the field cases. Follow the green diamond to a beacon.",85,286,680,18)
	label("Call your bird and hold the ring when the timer reaches zero.",85,323,680,18)
	label("Dusk at 24:00 elapsed    /    Queen at 25:00    /    Night at 27:00",85,380,700,17,FAINT)
	label("Free kit    •    Slingshot, 30 pebbles, small pack and dressing",85,447,680,17,GOLD)
	label("Packed    •    "+str(profile.data.kit.size())+" stacks     /     Pouch    "+str(profile.data.pouch)+" slots",85,487,600)
	panel(805,163,370,330,Color("203530"))
	label("F U T U R E   O P E R A T I O N S",831,188,350,16,FAINT,heavy)
	for i in 4: label(["The Back Garden","The Allotments","The Forgotten Park","The Scrapyard"][i],831,240+46*i,335,21,PAPER)
	label("Unavailable in this build",831,437,335,16,FAINT)
	button("Edit loadout",700,604,206,change.bind("Storage"))
	button("DEPLOY    ›",921,604,272,main.deploy,true)

func list_box(key,x,y,width,height):
	var sc=ScrollContainer.new()
	sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	place(sc,x,y,width,height)
	var stack=VBoxContainer.new()
	sc.add_child(stack)
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",5)
	scrolls[key]=sc
	sc.set_deferred("scroll_vertical",offsets.get(state+key,0))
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
		var w=Catalog.GUNS[id]
		line="%s    /    %d×%d damage    •    %.1f shots/s    •    %d %s"%[w.name,w.damage,w.pellets,1.0/w.delay,w.mag,w.ammo]
		if state=="Pack":
			var held=Catalog.GUNS[main.raid.player.weapon]
			line+="    /    %+d damage vs held"%(w.damage*w.pellets-held.damage*held.pellets)
	return line

func inventory():
	var trading=state=="Trading post"
	var raid=state=="Pack"
	var left=profile.bag if raid else profile.data.stash
	var right=profile.secure if raid else profile.data.kit
	var carry=left if raid else right
	if trading:
		for i in 6:
			button(Catalog.SHOPS.keys()[i],81+i*186,141,179,select_shop.bind(i),shop==i,45)
	else:
		label("Tap a stack to move it. Drag onto another list item to transfer.",81,149,695,17,FAINT)
		label("Load     %.1f  /  %d kg"%[Catalog.mass(carry),profile.capacity(carry)],878,147,310,18,GOLD,heavy,2)
	label("SELL   /   STORAGE" if trading else ("FIELD PACK" if raid else "STORAGE"),82,204,500,19,PAPER,heavy)
	label("BUY   /   SUPPLIES" if trading else ("SECURE POUCH   %d / %d"%[right.size(),profile.data.pouch] if raid else "RAID KIT   /   AT RISK"),652,204,538,19,PAPER,heavy)
	var a=list_box("a",81,245,544,294)
	var b=list_box("b",651,245,544,294)
	for id in left:
		var count=left[id]
		var line=(id if raid and Catalog.title(id).length()>19 else Catalog.title(id))+"   ×"+str(count)
		if trading:
			var n=min(count,profile.bundle(id))
			line+="    /   Sell %d for %d"%[n,max(1,int(Catalog.ITEMS[id][1]*.5))*n]
			row(a,left,id,line,sell.bind(id))
		elif raid:
			var group=HBoxContainer.new()
			a.add_child(group)
			row(group,left,id,line+("   •   Held" if id==main.raid.player.weapon else ""),transfer.bind(left,right,id,1))
			group.get_child(0).size_flags_horizontal=Control.SIZE_EXPAND_FILL
			if id in Catalog.GUNS or id in Catalog.MEDS:
				var act=Button.new()
				configure(act,"Use" if id in Catalog.MEDS else "Equip",use_item.bind(id))
				group.add_child(act)
			if Catalog.ITEMS[id][1]>0:
				var discard=Button.new()
				configure(discard,"Drop",drop_item.bind(id))
				group.add_child(discard)
		else:
			row(a,left,id,line+"       ›",transfer.bind(left,right,id,min(profile.bundle(id),count)))
	if trading:
		for id in Catalog.SHOPS.values()[shop]:
			if id=="Pouch upgrade": row(b,right,null,"Pouch slot +1   /   100 acorns",buy.bind(id))
			else:
				var n=profile.bundle(id)
				row(b,right,id,Catalog.title(id)+"   ×%d      /   %d acorns"%[n,Catalog.ITEMS[id][1]*n],buy.bind(id))
	else:
		for id in right: row(b,right,id,Catalog.title(id)+"   ×"+str(right[id])+"       ‹",transfer.bind(right,left,id,right[id]))
	if not a.get_child_count(): label("Empty storage",97,268,420,17,FAINT)
	if not b.get_child_count(): label("No items packed",666,268,400,17,FAINT)
	help=label("Pouch holds one non-issued item per slot. Tap Equip or Use to activate." if raid else "Weapons load automatically. Armour, sights and packs activate when carried.",84,554,1100,16,FAINT)
	if state=="Storage":
		button("Craft sight   /   3 scrap",653,606,275,craft)
		button("Prepare raid    ›",947,606,247,change.bind("Deploy"),true)

func craft():
	if profile.data.stash.get("Scrap",0)>=3:
		Catalog.add(profile.data.stash,"Scrap",-3)
		Catalog.add(profile.data.stash,"Sight")
		profile.save()
		feedback="Sight crafted"
	else: feedback="Requires three stored scrap"
	change(state)

func transfer(src,dst,id,count):
	if profile.move_item(src,dst,id,count):
		feedback="Moved   •   "+Catalog.title(id)
		if state=="Pack":
			main.raid.player.sync()
			main.raid.player.model.equip(main.raid.player.weapon)
		else: profile.save()
	else: feedback="Check weight, pouch space or issued gear"
	change(state)

func use_item(id):
	var player=main.raid.player
	if player.busy>0: return
	if id in Catalog.GUNS: player.select(id)
	else: player.heal(id)
	change("")

func drop_item(id):
	var items={}
	if profile.move_item(profile.bag,items,id):
		main.raid.forest.cache(main.raid.player.position,items,"Dropped kit",true)
		main.raid.player.sync()
		main.raid.player.model.equip(main.raid.player.weapon)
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
		var y=154+i*106
		label(id.to_upper(),84,y,720,21,GOLD,heavy)
		label(plan[3],84,y+37,740,17)
		if id in profile.data.rooms: label("Built",983,y+15,190,19,FAINT,heavy)
		else: button("%d acorns  +  %d %s"%[plan[0],plan[2],plan[1]],870,y+9,325,construct.bind(id))
	label("Materials come from storage.",820,617,378,16,FAINT)

func construct(id):
	if profile.construct(id):
		main.home_scene()
		feedback=id+" built"
	else: feedback="Check stored materials and acorns"
	change(state)

func settings():
	var options=profile.data.options
	var i=0
	for k in options:
		var x=91+568*(i%2)
		var y=169+int(i/2)*95
		label(k,x,y,210,22,PAPER,heavy)
		var value=str(options[k])
		if k in ["Shadows","Shake"]: value="On" if options[k] else "Off"
		button("−",x+238,y-5,60,option.bind(k,-1))
		label(value,x+307,y+2,92,21,GOLD,heavy,1)
		button("+",x+408,y-5,60,option.bind(k,1))
		i+=1
	label("Assist applies to touch and gamepads. Resolution changes 3D rendering only.",95,550,1090,17,FAINT)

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

func pause_menu():
	button("Resume",82,168,298,main.back,true)
	button("Settings",82,232,298,change.bind("Settings"))
	button("Edit touch layout",82,296,298,change.bind("Layout"))
	button("Abandon raid",82,372,298,confirm_loss)
	label("FIELD MANUAL",475,160,450,25,GOLD,heavy)
	if main.controls.mobile:
		var tips=[
			"Move with your left thumb. Push farther forward to sprint.",
			"Swipe the open right side to look. Tap AIM to zoom in or out.",
			"Hold the gold trigger to fire. Drag it to follow your target.",
			"Tap the ammo panel to switch weapons. SWAP changes shoulder.",
			"Move into a trunk and hold JUMP to climb. DUCK lets go.",
			"Tap DUCK to crouch, DODGE to evade and + HP to heal.",
			"Tap USE or the message near a supply case or beacon.",
			"Defend the beacon. Stand inside the ring when the bird arrives."
		]
		for i in tips.size(): label(tips[i],470,218+43*i,715,18)
		return
	for i in 8:
		label(["WASD   Move      Shift   Sprint      Ctrl   Crouch      Alt   Dodge","Space   Jump   /   Face a trunk and hold forward + jump to climb","Jump again to leap off   •   Crouch to drop","LMB   Fire      RMB   Aim      R   Reload      Q   Swap shoulder","1–3   Weapons      V   Cycle      F   Strike      G   Decoy","E   Loot or call bird      H   Heal      Tab   Pack      M   Map","Keep valuables in your pouch. Everything else is at risk.","A bird arrives 30 seconds after you call. Stay inside the ring."][i],476,221+42*i,710,17)

func confirm_loss():
	button("Confirm loss of pack",82,436,298,main.abandon,true)

func results():
	var report=profile.report
	label(report.reason.to_upper(),82,157,1000,46,GOLD,title_font)
	label("Time   %s         Kills   %d         XP   +%d"%[RaidClock.stamp(report.time),report.kills,report.xp],86,244,895,23)
	label("RETURNED TO STORAGE" if report.reason=="Extracted" else "POUCH RECOVERED   /   UNSECURED GEAR LOST",86,318,1000,18,FAINT,heavy)
	var stacks=[]
	for id in report.found: stacks.append(Catalog.title(id)+" ×"+str(report.found[id]))
	var l=label("     •     ".join(stacks) if stacks else "No items recovered",86,366,1070,20,PAPER)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	button("Return to treehouse    ›",838,602,354,main.return_home,true)
