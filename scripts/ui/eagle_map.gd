extends RefCounted

# Distance along the host's diameter, expressed in 20 Hz simulation ticks.
const Sites=preload("res://scripts/world/raiding_sites.gd")
const END=320
const HALF=114.0
const GOLD=Color("ffce47")
const MILK=Color("fff6ce")
const INK=Color("102329")
var target=END
var requested=false

func board(size):
	var side=minf(size.y-52,size.x*.62)
	return Rect2(size*.5-Vector2(196,0)-Vector2.ONE*side*.5,Vector2.ONE*side)

func pause_button(size):
	return Rect2(jump_button(size).get_center()+Vector2(-80,-438),Vector2(160,58))

func jump_button(size):
	return Rect2(board(size).get_center()+Vector2(board(size).size.x*.5+196,130)-Vector2(145,42),Vector2(290,84))

func heading(state):
	return Vector2(state.flight.x,state.flight.z).normalized()

func jump(ui):
	if requested: return
	requested=true
	ui.bridge.command("drop")

func handle(ui,event):
	if event.is_action_pressed("pause"): return false
	if event.is_action_pressed("jump") or event.is_action_pressed("use"):
		jump(ui)
	elif (event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT)) and event.pressed:
		var box=board(ui.size)
		if pause_button(ui.size).has_point(event.position):
			ui.main.menus.change("Paused")
		elif jump_button(ui.size).has_point(event.position):
			jump(ui)
		elif box.has_point(event.position) and not requested:
			var meters=(event.position-box.get_center())*(2*Oakwood.LIMIT/box.size.x)
			var tick=roundi((meters.dot(heading(ui.state))/HALF+1)*END*.5)
			if tick<ui.state.step-12: return true
			if tick<=ui.state.step+2:
				jump(ui)
			else:
				target=mini(tick,END)
				ui.bridge.command("markDrop",target)
	return true

func eagle(ui,at,dir,t):
	ui.draw_set_transform(at,dir.angle()+PI*.5,Vector2.ONE)
	ui.draw_circle(Vector2.ZERO,30,Color("102329ac"))
	ui.draw_arc(Vector2.ZERO,30,0,TAU,48,GOLD,3,true)
	for i in range(-2,3):
		var tail=Vector2(i*4,25-abs(i))
		ui.draw_line(Vector2(0,4),tail,INK,8,true)
		ui.draw_line(Vector2(0,4),tail,MILK,5,true)
	for side in [-1,1]:
		for i in 7:
			var root=Vector2(side*6,i*2-10)
			var tip=Vector2(side*(50-i*4)*(1+.07*sin(t*7)),i*5-17)
			ui.draw_line(root,tip,Color("251923"),11,true)
			ui.draw_line(root,tip,Color("a45224") if i<4 else Color("70353a"),7,true)
			ui.draw_line(root,root.lerp(tip,.61),Color("ec9436"),4,true)
	ui.draw_circle(Vector2.ZERO,12,Color("49212b"))
	ui.draw_circle(Vector2(0,-11),12,INK)
	ui.draw_circle(Vector2(0,-11),10,MILK)
	ui.draw_colored_polygon(PackedVector2Array([Vector2(-6,-17),Vector2(0,-29),Vector2(6,-17)]),GOLD)
	for x in [-7,7]: ui.draw_circle(Vector2(x,-14),2,INK)
	ui.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func draw(ui):
	var s=ui.state
	var box=board(ui.size)
	var center=box.get_center()
	var k=box.size.x/(2*Oakwood.LIMIT)
	var dir=heading(s)
	var tip=dir*HALF*k
	var here=center+tip*(2.0*s.step/END-1)
	var pin=center+tip*(2.0*target/END-1)
	var accent=[Color("b8f353"),Color("ffb548"),Color("9beffe")][int(s.map)]
	ui.draw_rect(Rect2(Vector2.ZERO,ui.size),Color("071f23"))
	ui.draw_rect(box.grow(5),GOLD)
	ui.draw_rect(box,Color("163839"))
	var rng=RandomNumberGenerator.new()
	rng.seed=8792
	for i in 490:
		var q=Vector2(rng.randf_range(-118,118),rng.randf_range(-118,118))
		var r=rng.randf_range(3,10)*k
		ui.draw_circle(center+q*k,r,Color("102f31"))
		ui.draw_circle(center+q*k+Vector2.UP*3,r*.86,accent*Color(.29,.41,.39))
	for i in range(-3,4):
		var offset=Vector2(i*32,Oakwood.LIMIT)*k
		var end=offset*Vector2(1,-1)
		ui.draw_line(center+offset,center+end,Color("ffffff22"),1)
		ui.draw_line(center+Vector2(offset.y,offset.x),center+Vector2(end.y,end.x),Color("ffffff22"),1)
	ui.draw_rect(Rect2(center-Vector2.ONE*112*k,Vector2.ONE*224*k),Color("e7b447ad"),false,3)
	ui.draw_circle(center+Oakwood.PLACES["The Pond"]*k,13*k,Color("2289ae"))
	ui.draw_line(center-tip,center+tip,INK,10,true)
	ui.draw_line(center-tip,here,Color("837b65"),4,true)
	ui.draw_dashed_line(here,center+tip,MILK,5,11)
	for sites in [Oakwood.Trail.SITES,Oakwood.PLACES]:
		for title in sites:
			var p=center+sites[title]*k
			ui.draw_circle(p,7,INK)
			ui.draw_circle(p,5,GOLD)
			var label=p+Vector2(0,23 if sites[title].y<=0 else -11)
			if title in ["Abandoned Outpost","Mushroom Grove","The Fallen Log"]: label.y=p.y+23
			label.x=clampf(label.x,box.position.x+62,box.end.x-62)
			ui.label_at(label,title,MILK,17)
	for i in 2:
		var at=center+Sites.POINTS[i]*k
		preload("res://scripts/ui/site_map.gd").alarm_icon(ui,at,9,-1)
		ui.label_at(at+Vector2(0,26),Sites.NAMES[i],MILK,16)
	ui.draw_line(here,pin,GOLD,3,true)
	ui.draw_arc(pin,16,0,TAU,32,GOLD,5,true)
	ui.draw_circle(pin,7,MILK)
	eagle(ui,here,dir,s.elapsed)
	var mid=center+Vector2(box.size.x*.5+196,0)
	ui.draw_rect(pause_button(ui.size),Color("18403f"))
	ui.label_at(pause_button(ui.size).get_center()+Vector2(0,7),"II   PAUSE",MILK,18)
	ui.label_at(mid-Vector2(0,221),preload("res://scripts/world/match_wood.gd").MAPS[int(s.map)].to_upper(),accent,23)
	ui.label_at(mid-Vector2(0,164),"EAGLE DROP",GOLD,40)
	ui.label_at(mid-Vector2(0,105),"Tap ahead on the route",MILK,21)
	ui.label_at(mid-Vector2(0,76),"to set your jump point.",MILK,21)
	ui.label_at(mid+Vector2(0,272),"!   Alarmed weapon caches",Color("ffab56"),17)
	ui.label_at(mid-Vector2(0,12),"AUTO JUMP" if target==END else "MARKED JUMP",accent,18)
	ui.label_at(mid+Vector2(0,41),"%.1f s"%maxf(0,(target-s.step)/20.0),MILK,46)
	var button=jump_button(ui.size)
	ui.draw_rect(button.grow(4),Color("ac5719"))
	ui.draw_rect(button,GOLD)
	ui.draw_rect(Rect2(button.position,Vector2(button.size.x,5)),MILK)
	ui.draw_string(ThemeDB.fallback_font,button.position+Vector2(0,53),"JUMP NOW" if not requested else "JUMPING…",HORIZONTAL_ALIGNMENT_CENTER,button.size.x,32,INK)
	ui.label_at(button.get_center()+Vector2(0,87),"Steer your leaf after jumping" if ui.main.controls.mobile else "Space / A   •   Jump now",MILK,18)
