extends Control
const Deck=preload("res://scripts/art/deck.gd")
const GOLD=Color("ffbf29")
const INK=Color("261508")
const PAPER=Color("fff9dc")
const MINT=Color("c6f457")
var main
var deck
var feet=Vector2(0,2.6)
var goal=-1
var nearby=-1
var stride=0.0
var visiting=false
var rectangles=[]
var exit_box=Rect2()
var use_box=Rect2()
var mode="walk"
var remaining=0.0
var hits=0
var shots=0
var best=0
var cursor=Vector2.ZERO
var pulse=0.0
var trail=0.0
var impact=Vector2.ZERO
var board=Vector2.ZERO
var gamepad=false

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	hide()

func enter():
	if not visiting:
		feet=Vector2(0,2.6)
		visiting=true
	if is_instance_valid(deck): deck.queue_free()
	deck=Deck.new()
	main.home.add_child(deck)
	deck.build(main.profile.data.rooms,main.profile.data)
	for node in main.scenery:
		if node is Node3D and node!=main.home.light: node.hide()
	main.home.env.fog_enabled=false
	deck.range_marker.show()
	deck.show()
	show()
	mode="walk"
	goal=-1
	main.home.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_ON
	var actor=main.portrait
	actor.position=Vector3(feet.x,.05,feet.y)
	actor.rotation.y=0
	actor.equip(main.primary(),main.profile.data.kit)
	deck.shade.position=Vector3(feet.x,.064,feet.y)
	var cam=main.lens
	cam.position=Vector3(0,11,14)
	cam.look_at(Vector3(0,.58,0))
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	main.home.reset_physics_interpolation()
	var pad=main.controls
	pad.buttons={}
	pad.weapon_panel=Rect2()
	pad.use_panel=Rect2()
	pad.swap_panel=Rect2()
	pad.plate_panel=Rect2()
	arrange()
	queue_redraw()

func leave(page):
	if page in ["Treehouse","Title",""]: visiting=false
	if not visible: return
	hide()
	if is_instance_valid(deck):
		deck.hide()
		deck.sign.hide()
	if main.home:
		main.home.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
		main.lens.projection=Camera3D.PROJECTION_PERSPECTIVE
		main.lens.position=Vector3(0,1.24,4.54)
		main.portrait.position=Vector3(1.22,0,1.04)

func arrange():
	if not visible or size.y<1: return
	main.lens.size=10.9*size.y/720.0
	rectangles.clear()
	for i in Deck.NAMES.size():
		var p=main.lens.unproject_position(Deck.station(i)+Vector3.UP*3.05)
		rectangles.append(Rect2(p-Vector2(88,29),Vector2(176,58)))
	exit_box=Rect2(size-Vector2(212,93)-main.hud.inset,Vector2(166,64))
	use_box=Rect2(Vector2(size.x*.5-181,size.y-108-main.hud.inset.y),Vector2(362,73))
	main.controls.rest=Vector2(160,size.y-144)+Vector2(main.hud.inset.x,-main.hud.inset.y)

func back():
	if mode!="walk":
		mode="walk"
		deck.range_marker.show()
		deck.sign.hide()
		main.controls.reset()
		main.portrait.equip(main.primary(),main.profile.data.kit)
		main.portrait.position=Vector3(feet.x,.05,feet.y)
		deck.shade.position=Vector3(feet.x,.064,feet.y)
		main.portrait.reset_physics_interpolation()
		deck.shade.reset_physics_interpolation()
	else: main.menus.change("Treehouse")

func visit(i):
	goal=-1
	main.sfx.play("click")
	if Deck.PAGES[i]=="Practice":
		main.controls.reset()
		deck.range_marker.hide()
		mode="ready"
		main.portrait.equip("Sling")
		main.portrait.position=Vector3(0,.05,3.5)
		main.portrait.rotation.y=0
		deck.shade.position=Vector3(0,.064,3.5)
		main.portrait.reset_physics_interpolation()
		deck.shade.reset_physics_interpolation()
	else: main.menus.change(Deck.PAGES[i])

func point(p):
	if exit_box.has_point(p):
		back()
		return true
	if mode=="round":
		shoot(p)
		return true
	if use_box.has_point(p):
		if mode!="walk": start_round()
		elif nearby>=0: visit(nearby)
		return true
	if mode!="walk": return true
	for i in rectangles.size():
		var tile=rectangles[i]
		tile.size.y+=176
		if tile.has_point(p):
			if i==nearby or rectangles[i].has_point(p): visit(i)
			else: goal=i
			return true
	return false

func handle(e):
	if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION: return
	if e.is_action_pressed("pause"):
		back()
		return
	if e is InputEventScreenTouch and e.pressed:
		if point(e.position): return
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		point(e.position)
		return
	if mode=="round":
		if e is InputEventMouseMotion:
			cursor=e.position
			gamepad=false
		if e.is_action_pressed("use") or e.is_action_pressed("fire"): shoot(cursor)
		return
	if e.is_action_pressed("use"):
		if mode!="walk": start_round()
		elif nearby>=0: visit(nearby)
		return
	if mode=="walk": main.controls.handle(e,size.x)

func start_round():
	hits=0
	trail=0
	shots=0
	pulse=0
	remaining=30
	mode="round"
	cursor=size*.5
	gamepad=not Input.get_connected_joypads().is_empty()
	deck.sign.show()
	move_target()
	main.sfx.play("call")

func move_target():
	deck.sign.position=Vector3(-6.4+fposmod(hits*4.87+4,12.8),1.26,-1.2+fposmod(hits*1.7,3.4))
	deck.sign.reset_physics_interpolation()
	board=main.lens.unproject_position(deck.sign.position)

func shoot(p):
	if remaining<=0: return
	impact=p
	trail=.15
	shots+=1
	main.portrait.kick=1
	main.sfx.play("snap")
	if board.distance_to(p)<=48:
		hits+=1
		pulse=.21
		main.sfx.play("confirm")
		move_target()

func tick(dt):
	arrange()
	deck.deliver(dt,main.time)
	deck.vendor.pose(dt)
	deck.vendor.gun.hide()
	deck.owl.flap(dt*.42)
	var friend=main.companion
	friend.visible=mode=="walk"
	var spot=main.portrait.position+Vector3(.98,0,.44)
	var direction=spot-friend.position
	if direction.length()>.14:
		friend.rotation.y=lerp_angle(friend.rotation.y,atan2(-direction.x,-direction.z),minf(1,dt*8))
		friend.position=friend.position.move_toward(spot,dt*5.9)
		friend.position.y=.08+absf(sin(main.time*8))*.21
	else:
		friend.position.y=.054
		friend.rotation.y=lerp_angle(friend.rotation.y,PI,minf(1,dt*5))
	var actor=main.portrait
	var pad=main.controls
	if mode=="round":
		remaining=maxf(0,remaining-dt)
		pulse=maxf(0,pulse-dt)
		trail=maxf(0,trail-dt)
		var stick=Input.get_vector("left","right","forward","back",.18)
		if stick.length()>.05:
			gamepad=true
			cursor=(cursor+stick*dt*740).clamp(Vector2.ZERO,size)
		deck.sign.position.x+=sin(remaining*3)*dt*2.35
		board=main.lens.unproject_position(deck.sign.position)
		actor.rotation.y=atan2(-deck.sign.position.x,3.5-deck.sign.position.z)
		if remaining<=0:
			mode="score"
			best=maxi(best,hits)
			deck.sign.hide()
			main.sfx.play("call")
	if mode!="walk":
		actor.pose(dt,0,"aim")
		queue_redraw()
		return
	var cmd=pad.sample(dt)
	var motion=cmd.move
	if motion.length()>.05: goal=-1
	var speed=8.2 if goal>=0 else (6.3 if cmd.sprint_held else 4.65)
	var next=feet+motion*dt*speed
	if goal>=0:
		next=feet.move_toward(Vector2(Deck.station(goal).x,-.64),dt*speed)
	next=next.clamp(Vector2(-8.47,-1.02),Vector2(8.47,4.22))
	var delta=next-feet
	feet=next
	actor.position=Vector3(feet.x,.05,feet.y)
	deck.shade.position=Vector3(feet.x,.064,feet.y)
	if delta.length()>.0001:
		actor.rotation.y=lerp_angle(actor.rotation.y,atan2(-delta.x,-delta.y),minf(dt*16,1))
		stride+=delta.length()
		if stride>.98:
			stride=0
			main.sfx.play("step",.45)
	actor.pose(dt,delta.length()/dt)
	nearby=-1
	for i in Deck.NAMES.size():
		if feet.distance_to(Vector2(Deck.station(i).x,-.64))<1.24: nearby=i
	queue_redraw()
	if goal>=0 and feet.distance_to(Vector2(Deck.station(goal).x,-.64))<.08:
		visit(goal)

func tag(rect,line,accent=false,px=23):
	var style=StyleBoxFlat.new()
	style.bg_color=GOLD if accent else INK
	style.border_color=INK if accent else Color("bb8743")
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	draw_style_box(style,rect)
	var font=main.menus.heavy
	var y=rect.position.y+(rect.size.y-font.get_height(px))*.5+font.get_ascent(px)
	draw_string(font,Vector2(rect.position.x,y),line,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,px,INK if accent else PAPER)

func _draw():
	if not visible: return
	tag(exit_box,"Lobby" if mode=="walk" else "Leave")
	if mode=="walk":
		for i in rectangles.size():
			tag(rectangles[i],Deck.NAMES[i],i==nearby or i==goal or i==5)
		if main.controls.mobile:
			var pad=main.controls
			var at=pad.origin if "move" in pad.fingers.values() else pad.rest
			draw_circle(at,94,Color("261508ae"))
			draw_arc(at,94,0,TAU,48,PAPER,3,true)
			draw_circle(at+pad.stick*64,36,MINT)
		if nearby>=0: tag(use_box,("Open " if main.controls.mobile else "Use   •   ")+Deck.NAMES[nearby],true)
		else: tag(use_box,"Tap a name or walk to a stall" if main.controls.mobile else "Click a name or use WASD + E",false,18)
	else:
		var center=size*.5
		if mode=="round":
			tag(Rect2(center.x-215,40,430,70),"%02d s     •     %d hits     •     %d shots"%[ceil(remaining),hits,shots],pulse>0)
			if trail>0:
				var source=main.lens.unproject_position(main.portrait.position+Vector3.UP*1.25)
				var progress=1.0-trail/.15
				draw_line(source.lerp(impact,maxf(progress-.36,0)),source.lerp(impact,progress),GOLD,5,true)
			if pulse>0:
				draw_arc(impact,32+(.21-pulse)*219,0,TAU,32,MINT,5,true)
			if gamepad:
				draw_arc(cursor,19,0,TAU,32,INK,7)
				draw_arc(cursor,19,0,TAU,32,PAPER,3)
				draw_circle(cursor,4,GOLD)
		else:
			tag(Rect2(center-Vector2(321,73),Vector2(642,75)),"SLINGSHOT PRACTICE" if mode=="ready" else "%d hits    /    %d shots    •    Best %d"%[hits,shots,best],true,30)
			tag(Rect2(center+Vector2(-321,4),Vector2(642,61)),"Hit moving targets for 30 seconds. Ammo is free.",false,20)
			tag(use_box,"Start round" if mode=="ready" else "Play again",true)
