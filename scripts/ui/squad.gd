extends Control

const INK=Color("0c2846ef")
const GOLD=Color("ffcf32")
const PAPER=Color("fff7d5")
const COLORS=[Color("5bffbc"),Color("69dfff"),Color("ffd367")]
const NAMES=["EMBER","ASH","FLINT"]
const BUGS=["Ant","Spider","Stag","Queen"]
var main
var bridge
var arena
var lens
var bird
var bodies={}
var crates=[]
var state={}
var me=0
var my_unit
var last=-1
var shots={}
var traces=[]
var asking=false
var waiting=false

func _ready():
	hide()
	mouse_filter=MOUSE_FILTER_IGNORE
	if OS.has_feature("web"): bridge=JavaScriptBridge.get_interface("OakSquad")

func lobby():
	if not bridge:
		main.menus.feedback="Open the web game to play online"
		main.menus.refresh()
		return
	waiting=true
	bridge.open()

func poll(dt):
	if not waiting: return
	var raw=bridge.read()
	if raw=="lobby":
		if visible: cleanup()
		return
	if not raw:
		if visible: cleanup()
		waiting=false
		return
	if not visible: enter(int(bridge.seat()))
	var snapshot=JSON.parse_string(raw)
	if snapshot and snapshot.step!=last: receive(snapshot)
	var pad=main.controls
	if pad.web_input:
		var batch=pad.web_input.drain()
		if batch:
			for row in JSON.parse_string(batch):
				handle(pad.web_event(row,size))
				if not visible: return
	var cmd=pad.sample(dt)
	bridge.drive(cmd.move.x,cmd.move.y,cmd.fire_held or cmd.has("fire"))
	animate(dt)

func enter(slot):
	me=slot
	asking=false
	last=-1
	main.menus.hide()
	main.home.hide()
	main.backdrop.hide()
	main.controls.reset()
	var pad=main.controls
	pad.buttons.clear()
	pad.radii.clear()
	for key in ["weapon_panel","swap_panel","plate_panel","use_panel"]: pad.set(key,Rect2())
	if pad.web_input: pad.web_input.enable(true)
	arena=Node3D.new()
	main.add_child(arena)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-57,-33,0)
	sun.light_color=Color("fff3d5")
	arena.add_child(sun)
	build()
	lens=Camera3D.new()
	arena.add_child(lens)
	lens.fov=57
	lens.current=true
	show()

func build():
	var m=Carve.new()
	for i in range(-23,23):
		for j in range(-23,23):
			var p=Vector3(i,0,j)
			var path=absf(i+.5)<2 or absf(j-4.5)<2 or p.length()<4
			var hue=Color("d49347") if path else Color("68b63b").lerp(Color("bcd943"),.5+.47*sin(i*.67+sin(j*.41)))
			m.quad(p,p+Vector3.RIGHT,p+Vector3.RIGHT+Vector3.BACK,p+Vector3.BACK,hue.darkened(.04+.04*cos(i*29+j*5)))
	for sign_x in [-1,1]:
		for i in range(-16,17,2):
			for a in [Vector3(i,0,16.6*sign_x),Vector3(16.6*sign_x,0,i)]:
				m.beam(a,a+Vector3.UP*.52,.085,.072,"844b33",5)
				m.block(a+Vector3.UP*.53,Vector3(.19,.18,.19),"ffbf3b")
	m.attach(arena)
	Woodland.beacon().attach(arena)
	var oak=Woodland.distant_oak(1)
	for i in 19:
		var tree=MeshInstance3D.new()
		tree.mesh=oak
		tree.position=Vector3(-24+(i%7)*8,-2,-22-5*(i/7)) if i<14 else Vector3(23*(1 if i%2 else -1),-2,-14+(i-14)*7)
		arena.add_child(tree)
	var plants=[Woodland.cluster(0),Woodland.cluster(1),Woodland.cluster(2),Woodland.cluster(3)]
	for i in 95:
		var tuft=MeshInstance3D.new()
		tuft.mesh=plants[i%4]
		tuft.position=Vector3(sin(i*1.71)*16,0,cos(i*2.18)*16)
		arena.add_child(tuft)
	bird=preload("res://scenes/bird.tscn").instantiate()
	arena.add_child(bird)
	bird.hide()
	for i in 3:
		var box=Carve.new()
		Woodland.crate(box,Vector3.ZERO)
		var node=box.attach(arena)
		var tag=Label3D.new()
		tag.text="◆  SUPPLIES"
		tag.font_size=52
		tag.modulate=GOLD
		tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		tag.position.y=1.65
		node.add_child(tag)
		crates.append(node)

func pos(u):
	return Vector3(u.x,0,u.z)

func body(u,scout):
	var key=int(u.id) if scout else -1-int(u.id)
	if not bodies.has(key):
		var v
		if scout:
			v=preload("res://scenes/squirrel.tscn").instantiate()
			arena.add_child(v)
			v.build(["Red","Grey","Black"][key],"Rifle")
		else:
			v=preload("res://scenes/insect.tscn").instantiate()
			arena.add_child(v)
			var kind=BUGS[int(u.kind)]
			v.build(kind,Creatures.TYPES[kind][6])
			v.scale=Vector3.ONE*Creatures.TYPES[kind][4]
		v.position=pos(u)
		v.rotation.y=u.yaw
		v.set_meta("hp",u.hp)
		bodies[key]=v
	var model=bodies[key]
	if model.get_meta("hp")>u.hp:
		model.sting=1
		if key==me: main.sfx.play("hurt",.55)
	model.set_meta("hp",u.hp)
	if scout and shots.get(key,0)<u.shots:
		model.kick=1
		main.sfx.play("Rifle",.38 if key==me else .16)
		traces.append([model.position+Vector3.UP,Vector3(u.tx,.63,u.tz),.1])
	shots[key]=u.shots if scout else 0
	return key

func receive(snapshot):
	if state.get("phase","")!=snapshot.phase: main.sfx.play("call" if snapshot.phase in ["hold","won"] else "ping")
	state=snapshot
	last=state.step
	var keep={}
	for p in state.players:
		keep[body(p,true)]=true
		if int(p.id)==me: my_unit=p
	for bug in state.bugs: keep[body(bug,false)]=true
	for key in bodies.keys():
		if not keep.has(key):
			bodies[key].queue_free()
			bodies.erase(key)
			shots.erase(key)
	for i in 3:
		crates[i].position=pos(state.boxes[i])
		crates[i].visible=not state.boxes[i].taken

func animate(dt):
	if not my_unit: return
	var factor=1-exp(-dt*18)
	for u in state.players+state.bugs:
		var scout=u.has("ammo")
		var model=bodies[int(u.id) if scout else -1-int(u.id)]
		model.position=model.position.lerp(pos(u),factor)
		model.rotation.y=lerp_angle(model.rotation.y,u.yaw,factor)
		if scout:
			model.pose(dt,6 if u.run else 0,"dead" if u.hp<=0 else ("aim" if u.delay>0 else "idle"))
		else: model.pose(dt,3,"idle")
	var focus=bodies[me].position
	lens.position=focus+Vector3(0,10,9)
	lens.look_at(focus+Vector3(0,0,-1))
	bird.visible=state.phase=="hold" and state.timer<12 or state.phase=="won"
	if bird.visible: bird.approach(Vector3.ZERO,Vector3.ZERO,state.timer,dt)
	for t in traces: t[2]-=dt
	traces=traces.filter(func(t): return t[2]>0)
	queue_redraw()

func quit_rect():
	return Rect2(size.x-154,26,125,58)

func handle(event):
	var click=event is InputEventScreenTouch or event is InputEventMouseButton
	if click and event.pressed and quit_rect().has_point(event.position) or event.is_action_pressed("pause"):
		if asking or state.get("phase") in ["won","lost"]:
			bridge.leave()
			cleanup()
			waiting=false
		else:
			asking=true
			queue_redraw()
		return
	if click and event.pressed: asking=false
	main.controls.handle(event,size.x)

func cleanup():
	main.controls.reset()
	if main.controls.web_input: main.controls.web_input.enable(false)
	arena.queue_free()
	main.home.show()
	main.lens.current=true
	main.menus.change("Title")
	bodies.clear()
	crates.clear()
	traces.clear()
	shots.clear()
	state={}
	my_unit=null
	hide()

func label_at(p,line,c=PAPER,px=18):
	var f=ThemeDB.fallback_font
	p.x-=f.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	draw_string_outline(f,p,line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color("0c233d"))
	draw_string(f,p,line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func _draw():
	if not visible or not my_unit: return
	var x=size.x*.5
	var pad=main.controls
	var phase=state.phase
	var ended=phase in ["won","lost"]
	var left=state.boxes.filter(func(b): return not b.taken).size()
	var goal={"recover":"Recover supplies   %d / 3"%(3-left),"queen":"Defeat the Ant Queen","call":"Enter the centre ring","hold":"Defend the ring","won":"Squad extracted","lost":"Squad lost"}[phase]
	for t in traces:
		if not lens.is_position_behind(t[1]): draw_line(lens.unproject_position(t[0]),lens.unproject_position(t[1]),GOLD,3,true)
	for p in state.players:
		var id=int(p.id)
		var at=Vector2(39,39+id*40)
		draw_rect(Rect2(at-Vector2(9,23),Vector2(191,37)),INK)
		label_at(at+Vector2(39,-2),NAMES[id]+(" •" if id==me else ""),COLORS[id],15)
		draw_rect(Rect2(at+Vector2(89,-12),Vector2(81,10)),Color("913541"))
		draw_rect(Rect2(at+Vector2(89,-12),Vector2(.81*p.hp,10)),COLORS[id])
		if not lens.is_position_behind(pos(p)):
			var point=lens.unproject_position(bodies[id].position+Vector3.UP*2.4)
			if point.y>100: label_at(point,NAMES[id] if p.hp else "REVIVE %d%%"%int(p.revive*50),COLORS[id],16)
	for bug in state.bugs:
		var point=pos(bug)+Vector3.UP*(4 if bug.kind==3 else 1.55)
		if lens.is_position_behind(point): continue
		var a=lens.unproject_position(point)
		if a.y<111: continue
		var hp=bug.hp/([48,72,120,215*state.players.size()][int(bug.kind)])
		draw_rect(Rect2(a-Vector2(22,0),Vector2(44,5)),INK)
		draw_rect(Rect2(a-Vector2(22,0),Vector2(44*minf(hp,1),5)),Color("ff5545"))
	draw_rect(Rect2(x-207,23,414,76),INK)
	label_at(Vector2(x,53),goal,GOLD,23)
	label_at(Vector2(x,82),"OAKWOOD    /    "+RaidClock.stamp(ceili(state.timer))+"    •    %d kills"%state.kills)
	var map_pos=Vector2(size.x-108,186)
	draw_circle(map_pos,78,INK)
	draw_arc(map_pos,16,0,TAU,32,COLORS[0],2)
	for box in state.boxes:
		if not box.taken: draw_circle(map_pos+Vector2(box.x,box.z)*3.3,6,GOLD)
	for b in state.bugs: draw_circle(map_pos+Vector2(b.x,b.z)*3.3,6 if b.kind==3 else 3,Color("ff6457"))
	for member in state.players: draw_circle(map_pos+Vector2(member.x,member.z)*3.3,5,COLORS[int(member.id)])
	draw_rect(quit_rect(),INK)
	label_at(quit_rect().get_center()+Vector2(0,7),"Exit" if ended else "Confirm?" if asking else "Leave",PAPER,20)
	var rest=Vector2(151,size.y-132)
	var trigger=Vector2(size.x-155,size.y-136)
	pad.buttons={"fire":trigger}
	pad.radii={"fire":94}
	pad.rest=rest
	if pad.mobile and not ended:
		draw_circle(rest,92,INK)
		draw_circle(rest+pad.stick*62,32,COLORS[0])
		draw_circle(trigger,80,INK)
		draw_arc(trigger,77,0,TAU,48,GOLD,5)
		label_at(trigger+Vector2(0,8),"FIRE",GOLD,24)
	var hint="Hold Fire to target nearby bugs" if pad.mobile else "WASD to move    •    Hold left click to fire"
	if phase=="hold": hint="At least one living scout must be inside at pickup"
	if my_unit.hp<=0: hint="Downed   •   A teammate can revive you in 2s"
	if ended: hint="Use Exit to return to the title"
	if asking: hint="Tap Leave again to exit   •   Match continues"
	label_at(Vector2(x,size.y-60),"RELOADING" if my_unit.reload else "%d / 18   •   Oakheart rifle"%my_unit.ammo,GOLD,20)
	label_at(Vector2(x,size.y-28),hint)
	if ended:
		draw_rect(Rect2(x-256,size.y*.5-60,512,120),INK)
		label_at(Vector2(x,size.y*.5),goal,GOLD,32)
		label_at(Vector2(x,size.y*.5+33),"%d squad kills"%state.kills)
