extends Control

const INK=Color("10281eef")
const GOLD=Color("ffbf29")
const PAPER=Color("fff7d5")
const COLORS=[Color("5bffbc"),Color("69dfff"),Color("ffd367")]
const NAMES=["EMBER","ASH","FLINT","HAZEL","OAK","NUT","BEECH","PINE","DUSK","LEAF","FERN","BARK"]
const TEAMS=["Clover","Briar","Ember","Frost"]
const RED=Color("ff7262")
const Firefly=preload("res://scripts/art/firefly.gd")
const SIGNALS=["","Hi!","Over here!","Great job!"]
var junior=false
var pal
var sparks=[]
var rivals=false
var bots=false
const ZONE_BLUE=Color("67ebff")

func watching():
	if state.get("field",false) and (my_unit.out or my_unit.get("boarded",false)):
		var live=state.players.filter(func(p): return p.hp>0 and p.id!=me)
		for p in live:
			if p.team==my_unit.team: return p
		if live: return live[arena.witness%live.size()]
	if bots and my_unit.out:
		for p in state.players:
			if not p.bot and p.hp>0: return p
	return my_unit

func draw_boundary(unit):
	var center=Vector2(state.zone.x,state.zone.z)
	var here=Vector2(unit.x,unit.z)
	var gap=center.distance_to(here)-state.zone.r
	if main.match_active and arena.relaxed and state.timer<=0: return
	if gap>0:
		draw_rect(Rect2(Vector2.ZERO,size),Color("1a75fa29"))
		var direction=here.direction_to(center)
		if main.match_active:
			var guide=main.hud.guide
			if guide.get("kind","")=="danger" and guide.has("point"):
				var point=Oakwood.flat(guide.point)
				if here.distance_to(point)>1: direction=here.direction_to(point)
			direction=direction.rotated(lens.global_rotation.y)
		var tip=size*.5+direction*111
		var base=tip-direction*28
		var side=direction.orthogonal()*14
		draw_colored_polygon(PackedVector2Array([tip,base+side,base-side]),ZONE_BLUE)
		label_at(Vector2(size.x*.5,154),"Return to safety   •   %d m"%ceili(gap),ZONE_BLUE,22)
	if absf(gap)>25 or state.zone.r<=0: return
	var previous=null
	var steps=maxi(48,ceili(state.zone.r*TAU/1.4))
	var first=0
	var stop=steps+1
	# Only the arc within 25 m can be visible. Skip the far side of the
	# early, wide circles without changing the spacing of the rendered line.
	var distance=here.distance_to(center)
	if distance+state.zone.r>25 and distance>0:
		var ratio=(distance*distance+state.zone.r*state.zone.r-625)/(2.0*distance*state.zone.r)
		var arc=acos(clampf(ratio,-1.0,1.0))
		var angle=(here-center).angle()
		first=floori((angle-arc)*steps/TAU)
		stop=ceili((angle+arc)*steps/TAU)+1
	for i in range(first,stop):
		var edge=center+Vector2.from_angle(TAU*i/steps)*state.zone.r
		if edge.distance_squared_to(here)>625:
			previous=null
			continue
		var world=Oakwood.at(edge)+Vector3.UP*.24
		if lens.is_position_behind(world):
			previous=null
			continue
		var screen=lens.unproject_position(world)
		if previous!=null:
			draw_line(previous,screen,Color("154b90"),9,true)
			draw_line(previous,screen,ZONE_BLUE,5,true)
		previous=screen


func adventure():
	if not bridge: return
	waiting=true
	bridge.adventure()

func wave_rect(i):
	return Rect2(30,161+i*61,145,54)

func meadow():
	pal=MeshInstance3D.new()
	pal.mesh=preload("res://scripts/art/neighbours.gd").build(bridge.pet() if bridge else "Rabbit")
	arena.add_child(pal)
	pal.scale=Vector3.ONE*.84
	var m=Carve.new()
	m.oval(Vector3.ZERO,Vector3.ONE*.076,"fff196",6,4)
	var glow=StandardMaterial3D.new()
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color=Color("fff8a1")
	var mesh=m.bake()
	for i in 75:
		var fly=MeshInstance3D.new()
		fly.mesh=mesh
		fly.material_override=glow
		arena.add_child(fly)
		fly.position=Vector3(sin(i*32.6)*15,1,cos(i*1.043)*15)
		sparks.append(fly)
	arena.get_child(0).light_color=Color("c3baff")

func glow_tick(focus,dt):
	var t=state.elapsed
	var target=focus+Vector3(1.25,.13*abs(sin(t*6)),1.25)
	if pal.position.distance_to(target)>6: pal.position=target
	pal.position=pal.position.lerp(target,1-exp(-dt*6))
	pal.rotation.y=bodies[me].rotation.y
	for i in sparks.size():
		sparks[i].position.y=1.1+.67*sin(i+t*1.4)
		sparks[i].scale=Vector3.ONE*(.68+.44*sin(i+t*3))
	for i in crates.size():
		crates[i].position.y=.27+.21*sin(t*2+i)

var packs=[]
var previous_bag=[]

func loadout():
	var selected=[]
	var kit=main.profile.data.kit
	for id in kit:
		if id in Catalog.GUNS and id!="Sling":
			selected.append(id)
			break
	for id in ["Helmet","Vest","Medkit","Bandage","Pack"]:
		if kit.has(id): selected.append(id)
	var rest=kit.duplicate()
	for id in selected: Catalog.add(rest,id,-1)
	if Catalog.mass(rest)>main.profile.capacity(rest): selected.erase("Pack")
	return selected

func stake(selected):
	if selected.is_empty(): return true
	if selected!=loadout(): return false
	var profile=main.profile
	var rest=profile.data.kit.duplicate()
	for item in selected: Catalog.add(rest,item,-1)
	return profile.commit_gear(profile.data.stash,rest)==""

func sync_packs():
	while packs.size()<state.drops.size():
		var pack=MeshInstance3D.new()
		pack.mesh=forest.pack_mesh
		arena.add_child(pack)
		packs.append(pack)
	for i in packs.size():
		packs[i].visible=i<state.drops.size()
		if packs[i].visible: packs[i].position=pos(state.drops[i])+Vector3.UP*.15

func rival_cargo():
	sync_packs()
	site_count=int(state.teams[int(my_unit.team)])
	cargo.clear()
	for item in my_unit.bag+my_unit.kit:
		if item is String: Catalog.add(cargo,item)
		else: Catalog.add(cargo,FINDS[int(item)],AMOUNTS[int(item)])
	if my_unit.bag.size()>previous_bag.size() or (my_unit.bag.size()==previous_bag.size() and my_unit.bag!=previous_bag):
		var item=my_unit.bag.back()
		if my_unit.bag.size()==previous_bag.size():
			for slot in my_unit.bag.size():
				if my_unit.bag[slot]!=previous_bag[slot]:
					item=my_unit.bag[slot]
					break
		notice="Recovered "+(item if item is String else FINDS[int(item)])
		notice_until=state.step+48
		main.sfx.play("ping")
	previous_bag=my_unit.bag
	if state.phase in ["won","lost"] and not state.get("field",false): settle()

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
var blend_left=0.0
var shots={}
var traces=[]
var asking=false
var waiting=false
var forest
var clock
var banked=false
var receipt=""
var cargo={}
var site_count=0
var notice=""
var notice_until=0
const SIGNAL_NAMES=["Enemy","Loot here","Need ammo","Need healing","Follow","Defend","Retreat","Revive me","Friendly","Give me your nuts!"]
var panel_open=false
var summary=false
var last_left=0
var payout=""
var watching_end=false
var stamp=0
var winner=false
const FINDS=["Fibre","Medkit","Scrap","Wild honey","Vest","Battery","Amber","Rifle","Precision","Medkit","Cap","Seeds","Pistol","Scatter","Tactical","Royal","Helmet","Acorn grenade","Bark plate","Thorn","Cannon","Decoy"]
const AMOUNTS=[3,1,4,2,1,2,1,1,1,2,4,24,1,1,1,1,1,1,1,1,1,1]

func build_raid(duration):
	clock=RaidClock.new(duration==600)
	forest=Oakwood.new()
	arena.add_child(forest)
	forest.setup(false)
	forest.detail(main.profile.data.options.Shadows==1)
	forest.prepare_camera_cover()
	for cache in forest.caches: cache.object.hide()
	if me==0 and bridge:
		bridge.terrain(JSON.stringify(collision_map()))

# Project ground-level trunks, rocks and walls onto the host's movement plane.
func collision_map(deck_height=null):
	var walls=[]
	for obj in forest.get_children():
		if not obj is StaticBody3D or not obj.get_child_count(): continue
		if not obj.get_child(0) is CollisionShape3D: continue
		var shape=obj.get_child(0).shape
		var p=obj.position
		var y=Oakwood.height(p.x,p.z)+.58 if deck_height==null else deck_height+1.0
		if shape is CylinderShape3D and absf(p.y-y)<shape.height*.5:
			walls.append([p.x,p.z,shape.radius+.24,0])
		elif shape is BoxShape3D and absf(p.y-y)<shape.size.y*.5:
			walls.append([p.x,p.z,shape.size.x*.5+.22,shape.size.z*.5+.22])
	return walls

func onboard():
	if state.get("field",false): return my_unit.get("boarded",false) if state.raid else my_unit.place==1 and not state.draw
	if bots: return state.phase=="won" and not my_unit.out
	return state.phase=="won" and my_unit.boarded and my_unit.hp>0 and Vector2(my_unit.x,my_unit.z).distance_to(Oakwood.EXITS[int(state.exit)])<=4.01

func settle():
	if banked: return
	if not onboard():
		receipt=("No loot saved" if state.draw else "Team eliminated" if state.phase=="lost" else "Your partner won the match!") if bots else "Left behind   •   No loot saved"
		return
	var profile=main.profile
	var old=profile.data.stash.duplicate()
	for item in cargo: Catalog.add(profile.data.stash,item,cargo[item])
	if profile.save():
		banked=true
		receipt="Carried loot saved to storage" if bots else "Saved to storage   •   %d caches"%site_count
	else:
		profile.data.stash=old
		receipt="Save failed   •   Tap Retry"

func cargo_update():
	if rivals:
		rival_cargo()
		return
	var previous=site_count
	site_count=0
	cargo.clear()
	for i in state.boxes.size():
		if state.boxes[i].taken:
			site_count+=1
			Catalog.add(cargo,FINDS[i],AMOUNTS[i])
			if crates[i].visible:
				notice="+%d %s"%[AMOUNTS[i],FINDS[i]]
				notice_until=state.step+60
	if previous<site_count: main.sfx.play("ping")
	if state.defeated: cargo["Royal jelly"]=1
	if state.phase in ["won","lost"] and not state.get("field",false): settle()


func _ready():
	hide()
	mouse_filter=MOUSE_FILTER_IGNORE
	if OS.has_feature("web"): bridge=JavaScriptBridge.get_interface("OakSquad")

func patrol():
	if not bridge: return
	waiting=true
	bridge.patrol(main.profile.relaxed_enabled(main.controls.mobile))

func lobby():
	if not bridge:
		main.menus.feedback="Open the web game to play online"
		main.menus.refresh()
		return
	waiting=true
	bridge.open(JSON.stringify(loadout()))

func poll(dt):
	if not waiting: return
	# Keep sampling input and animating between host ticks without copying
	# thousands of bytes back into Godot every physics frame.
	var raw=bridge.read(last) if OS.has_feature("web") else bridge.read()
	if raw=="lobby":
		if main.match_active: finish_match()
		elif visible: cleanup()
		return
	if not raw:
		if main.match_active: finish_match()
		elif visible: cleanup()
		waiting=false
		return
	var snapshot=state if raw=="same" else JSON.parse_string(raw)
	if snapshot.get("bots",false):
		if not main.match_active:
			if snapshot.get("raid",false) and not stake(JSON.parse_string(bridge.selected())):
				bridge.leave()
				waiting=false
				main.menus.feedback="Gear changed. Reopen Online squad."
				main.menus.refresh()
				return
			start_match(snapshot,int(bridge.seat()))
		if snapshot.step!=last: match_frame(snapshot)
		var ended=finished()
		if not ended:
			main.raid.interpolate(dt)
			queue_redraw()
		if ended or not my_unit.hp:
			var input=main.controls
			if input.web_input:
				var events=input.web_input.drain()
				if events:
					for row in JSON.parse_string(events):
						handle(input.web_event(row,size))
						if not visible: return
		return
	if not visible:
		if snapshot.get("rivals",false) and not stake(JSON.parse_string(bridge.selected())):
			bridge.leave()
			waiting=false
			main.menus.feedback="Could not save loadout • raid cancelled"
			main.menus.refresh()
			return
		enter(int(bridge.seat()),snapshot.get("duration",0),snapshot.get("junior",false))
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

func enter(slot,duration=0,family=false):
	junior=family
	banked=false
	receipt=""
	notice_until=0
	site_count=0
	cargo.clear()
	me=slot
	asking=false
	last=-1
	main.menus.hide()
	main.home.hide()
	main.controls.reset()
	var pad=main.controls
	pad.buttons.clear()
	pad.radii.clear()
	for key in ["weapon_panel","swap_panel","plate_panel","use_panel"]: pad.set(key,Rect2())
	if pad.web_input: pad.web_input.enable(true)
	arena=Node3D.new()
	main.add_child(arena)
	if duration:
		main.home.find_children("*","WorldEnvironment",false,false)[0].environment=null
		build_raid(duration)
	else:
		build()
	if junior: meadow()
	setup_props(9 if junior else 12 if forest else 3)
	lens=Camera3D.new()
	arena.add_child(lens)
	lens.fov=57
	lens.current=true
	show()

func build():
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-57,-33,0)
	sun.light_color=Color("fff3d5")
	arena.add_child(sun)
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

func setup_props(count):
	bird=preload("res://scenes/bird.tscn").instantiate()
	arena.add_child(bird)
	bird.hide()
	for i in count:
		var box=Carve.new()
		if junior: Firefly.lantern(box)
		else: Woodland.crate(box,Vector3.ZERO)
		var node=box.attach(arena)
		var tag=Label3D.new()
		if junior:
			var lamp=OmniLight3D.new()
			lamp.position.y=1.3
			lamp.light_color=Color("ffb333")
			lamp.light_energy=2.5
			lamp.omni_range=4
			node.add_child(lamp)
		tag.text="★" if junior else "◆  "+FINDS[i] if forest else "◆  SUPPLIES"
		tag.visibility_range_end=16
		tag.font_size=52
		tag.modulate=GOLD
		tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		tag.position.y=2.15 if junior else 1.65
		node.add_child(tag)
		crates.append(node)

func pos(u):
	return Vector3(u.x,u.y,u.z) if u.has("y") else (Oakwood.at(Vector2(u.x,u.z)) if forest else Vector3(u.x,0,u.z))

func body(u,scout):
	var key=int(u.id) if scout else -1-int(u.id)
	if not bodies.has(key):
		var v
		if scout:
			v=preload("res://scenes/squirrel.tscn").instantiate()
			arena.add_child(v)
			if junior:
				var outfit=bridge.costume() if bridge and key==me else "Sunburst"
				v.build(["Red","Grey","Black"][key],"Sling",{"Outfit":outfit,"Coat":"Natural","Pattern":"Freckles"})
			else: v.build(["Red","Grey","Black"][key%3],u.get("gun","Rifle"))
		elif junior:
			v=Firefly.new()
			arena.add_child(v)
			v.build(u.kind==3)
		else:
			v=preload("res://scenes/insect.tscn").instantiate()
			arena.add_child(v)
			var kind=BUGS[int(u.kind)]
			v.build(kind,Creatures.TYPES[kind][6])
			v.scale=Vector3.ONE*Creatures.TYPES[kind][4]
		v.position=pos(u)
		v.rotation.y=u.yaw
		v.reset_physics_interpolation()
		v.set_meta("hp",u.hp)
		bodies[key]=v
	var model=bodies[key]
	if model.get_meta("hp")>u.hp:
		model.sting=1
		if key==me: main.sfx.play("hurt",.55)
	model.set_meta("hp",u.hp)
	if scout: model.visible=not u.get("out",false)
	if scout and shots.get(key,0)<u.shots:
		model.kick=1
		main.sfx.play("Blaster" if junior else u.get("gun","Rifle"),.38 if key==me else .16)
		traces.append([model.position+Vector3.UP,Vector3(u.tx,.63+(Oakwood.height(u.tx,u.tz) if forest else 0),u.tz),.1])
	shots[key]=u.shots if scout else 0
	return key

func begin_snapshot(step):
	# 20 Hz host. Spread each correction evenly across its sample interval
	# instead of easing to a near stop before every next packet.
	blend_left=clampf((step-last)*.05,.05,.10) if last>=0 else 0.0
	last=step

func blend_step(dt):
	var weight=minf(dt/blend_left,1.0) if blend_left>0 else 1.0
	blend_left=maxf(0.0,blend_left-dt)
	return weight

func move_remote(body,target,yaw,weight):
	# Lift rides, spawns and large corrections must not sweep across the map.
	if body.position.distance_squared_to(target)>64:
		body.position=target
		body.rotation.y=yaw
		body.reset_physics_interpolation()
		return true
	if body.position!=target: body.position=body.position.lerp(target,weight)
	if not is_equal_approx(body.rotation.y,yaw): body.rotation.y=lerp_angle(body.rotation.y,yaw,weight)
	return false

func receive(snapshot):
	if state.get("phase","")!=snapshot.phase: main.sfx.play("call" if snapshot.phase in ["hold","won"] else "ping")
	state=snapshot
	bots=state.get("bots",false)
	rivals=state.get("rivals",false)
	begin_snapshot(state.step)
	var keep={}
	for p in state.players:
		keep[body(p,true)]=true
		if int(p.id)==me: my_unit=p
	for bug in state.bugs: keep[body(bug,false)]=true
	for key in bodies.keys():
		if not keep.has(key):
			if key<0: Firefly.puff(arena,bodies[key].position)
			bodies[key].queue_free()
			bodies.erase(key)
			shots.erase(key)
	if forest:
		forest.set_autumn(bots and not state.get("raid",false))
		clock.elapsed=state.elapsed
		forest.cycle(clock.sky_time(),pos(watching()))
		for beacon in forest.beacons: beacon.visible=not bots
		cargo_update()
	for i in crates.size():
		crates[i].position=pos(state.boxes[i])
		if junior and state.boxes[i].taken and crates[i].visible:
			main.sfx.play("loot")
			Firefly.puff(arena,crates[i].position)
		crates[i].visible=not state.boxes[i].taken
	if junior and state.phase=="won" and bridge: bridge.award()

func animate(dt):
	if not my_unit: return
	var factor=blend_step(dt)
	for u in state.players+state.bugs:
		var scout=u.has("ammo")
		var model=bodies[int(u.id) if scout else -1-int(u.id)]
		move_remote(model,pos(u),u.yaw,factor)
		if scout:
			model.pose(dt,6 if u.run else 0,"dead" if u.hp<=0 else ("aim" if u.delay>0 else "idle"))
		else: model.pose(dt,3,"idle")
	var focus=bodies[int(watching().id)].position
	if junior: glow_tick(focus,dt)
	var old_lens=lens.position
	lens.position=focus+Vector3(0,10,9)
	lens.look_at(focus+Vector3(0,0,-1))
	if old_lens.distance_squared_to(lens.position)>64: lens.reset_physics_interpolation()
	bird.visible=not bots and ((state.phase=="hold" and state.timer<12) or state.phase=="won")
	if forest: forest.camera_clearance(13.8,focus.y)
	if bird.visible:
		var pad=Oakwood.at(Oakwood.EXITS[int(state.exit)]) if forest else Vector3.ZERO
		bird.approach(pad,focus,state.timer,dt)
	for t in traces: t[2]-=dt
	traces=traces.filter(func(t): return t[2]>0)
	queue_redraw()

func quit_rect():
	return Rect2(size.x-154,26,125,58)

func handle(event):
	var click=event is InputEventScreenTouch or event is InputEventMouseButton
	if junior and click and event.pressed:
		for i in 3:
			if wave_rect(i).has_point(event.position):
				bridge.wave(i+1)
				return
	if main.match_active and arena.field:
		if field_input(event): return
	if click and event.pressed and quit_rect().has_point(event.position) or event.is_action_pressed("pause"):
		if forest and onboard() and not banked and not asking:
			settle()
			asking=not banked
			return
		if asking or state.get("phase") in ["won","lost"]:
			if main.match_active:
				leave_match()
				return
			bridge.leave()
			cleanup()
			waiting=bridge.read()=="lobby"
		else:
			asking=true
			queue_redraw()
		return
	if click and event.pressed: asking=false
	main.controls.handle(event,size.x)

func cleanup():
	main.controls.reset()
	if main.controls.web_input: main.controls.web_input.enable(false)
	if forest:
		arena.remove_child(forest)
		forest.queue_free()
		forest=null
		main.home.find_children("*","WorldEnvironment",false,false)[0].environment=main.home.env
	arena.queue_free()
	main.home.show()
	main.lens.current=true
	main.menus.change("Title")
	bots=false
	rivals=false
	junior=false
	pal=null
	sparks.clear()
	packs.clear()
	previous_bag=[]
	bodies.clear()
	crates.clear()
	traces.clear()
	shots.clear()
	state={}
	last=-1
	my_unit=null
	hide()

func label_at(p,line,c=PAPER,px=18):
	var f=ThemeDB.fallback_font
	p.x-=f.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	draw_string_outline(f,p,line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color("1b110a"))
	draw_string(f,p,line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func _draw():
	if not visible or not my_unit: return
	if main.match_active:
		draw_match()
		return
	var x=size.x*.5
	var pad=main.controls
	var phase=state.phase
	var ended=phase in ["won","lost"]
	var left=state.boxes.filter(func(b): return not b.taken).size()
	var goal={"standing":"Last team standing","recover":"Recover supplies   %d / 3"%(3-left),"queen":"Defeat the Ant Queen","call":"Enter the centre ring","hold":"Defend the ring","won":"Squad extracted","lost":"Squad lost"}[phase]
	if forest:
		if phase=="recover": goal="Collect two caches   %d / 2"%site_count
		if phase=="call": goal="Enter a green ring to call"
		if phase=="hold": goal="Board at "+Oakwood.CALLSIGNS[int(state.exit)]
		if rivals:
			if phase=="call" and site_count<2: goal="Rival pickup unlocked"
			if state.contested: goal="Contested • clear the ring"
			if my_unit.out: goal="Eliminated"
		if ended: goal="Extracted" if onboard() else "Left behind"
	if bots:
		if not ended:
			draw_boundary(watching())
			goal="Final showdown" if state.left==2 else "Last team standing"
			if state.timer<=0: goal="Sudden death"
		else: goal="Victory!" if phase=="won" else "Draw" if state.draw else "Team eliminated"
	if junior:
		goal={"recover":"Find the lanterns   %d / 9"%(9-left),"queen":"Pop King Bumble’s bubbles!","call":"Meet in the green circle","hold":"Here comes the eagle!","won":"The meadow is glowing!","lost":"Time for a rest!"}[phase]
		if not ended:
			for i in 3:
				var r=wave_rect(i)
				draw_rect(r,INK)
				label_at(r.get_center()+Vector2(0,7),SIGNALS[i+1],PAPER,18)
	for t in traces:
		if lens.is_position_behind(t[1]): continue
		if junior:
			var dot=lens.unproject_position(t[0].lerp(t[1],1-t[2]*10))
			draw_circle(dot,13,Color("46f7fda0"))
			draw_arc(dot,13,0,TAU,20,PAPER,2)
			draw_circle(dot-Vector2(5,6),3,Color.WHITE)
		else: draw_line(lens.unproject_position(t[0]),lens.unproject_position(t[1]),GOLD,3,true)
	var row=0
	for p in state.players:
		var id=int(p.id)
		var ally=not rivals or p.team==my_unit.team
		var tint=COLORS[id%3] if ally else RED
		var at=Vector2(39,39+row*40)
		if ally:
			row+=1
			draw_rect(Rect2(at-Vector2(9,23),Vector2(191,37)),INK)
			label_at(at+Vector2(39,-2),NAMES[id]+(" •" if id==me else ""),tint,15)
			draw_rect(Rect2(at+Vector2(89,-12),Vector2(81,10)),Color("913541"))
			draw_rect(Rect2(at+Vector2(89,-12),Vector2(.81*p.hp,10)),tint)
			if rivals: draw_rect(Rect2(at+Vector2(89,0),Vector2(1.35*p.armour,4)),Color.WHITE)
		if p.get("out",false) or lens.is_position_behind(pos(p)): continue
		var point=lens.unproject_position(bodies[id].position+Vector3.UP*2.4)
		var tag=NAMES[id] if ally else "RIVAL"
		if bots and not ally: tag="AI  •  "+["Hazel","Pine","Fern","Maple","Ash","Birch"][int(p.team)-1]
		if junior and p.wave>0: tag=SIGNALS[int(p.sign)]
		if not p.hp: tag="REVIVE %d%%"%int(p.revive*50) if ally else "DOWN"
		if point.y>100: label_at(point,tag,tint,16)
	if rivals:
		for d in state.drops:
			var point=pos(d)+Vector3.UP*1.6
			if not lens.is_position_behind(point): label_at(lens.unproject_position(point),"◆ LOOT",GOLD,15)
	for bug in state.bugs:
		var point=pos(bug)+Vector3.UP*(4 if bug.kind==3 else 1.55)
		if lens.is_position_behind(point): continue
		var a=lens.unproject_position(point)
		if a.y<111: continue
		if junior and bug.kind==3: label_at(a-Vector2(0,10),"King Bumble",GOLD)
		var hp=bug.hp/([48,72,120,215*state.players.size()][int(bug.kind)])
		draw_rect(Rect2(a-Vector2(22,0),Vector2(44,5)),INK)
		draw_rect(Rect2(a-Vector2(22,0),Vector2(44*minf(hp,1),5)),Color("ff5545"))
	draw_rect(Rect2(x-207,23,414,76),INK)
	label_at(Vector2(x,53),goal,GOLD,23)
	var region="LANTERN HUNT" if junior else clock.phase() if forest else "OAKWOOD"
	if bots:
		var remaining=state.players.filter(func(p): return p.bot and not p.out).size()
		label_at(Vector2(x,82),"%d teams   •   %d AI   •   "%[state.left,remaining]+RaidClock.stamp(ceili(state.timer)))
	else: label_at(Vector2(x,82),region+"    /    "+RaidClock.stamp(ceili(state.timer))+("    •    %d pops" if junior else "    •    %d defeated")%state.kills)
	if forest:
		var status="%d / 12 caches"%site_count
		if rivals: status="%s   •   %d downs   •   Bag %d / %d"%[TEAMS[int(my_unit.team)],my_unit.frags,my_unit.bag.size(),20 if "Pack" in my_unit.kit else 10]
		elif state.defeated: status+="  •  Royal jelly"
		elif state.queen: status+="  •  Queen hunting"
		if state.step<notice_until: status=notice
		label_at(Vector2(x,124),status,GOLD,19)
	var map_pos=Vector2(size.x-108,186)
	var zoom=71.0/Oakwood.LIMIT if forest else 3.3
	draw_circle(map_pos,78,INK)
	if forest:
		draw_rect(Rect2(map_pos-Vector2(73,73),Vector2(146,146)),INK)
		if bots:
			var center=map_pos+Vector2(state.zone.x,state.zone.z)*zoom
			draw_circle(center,3,ZONE_BLUE)
			draw_arc(center,maxf(1,state.zone.r*zoom),0,TAU,96,ZONE_BLUE,2.5,true)
		for i in 3:
			if not bots and (state.exit==-1 or state.exit==i):
				draw_arc(map_pos+Oakwood.EXITS[i]*zoom,8 if state.exit==i else 6,0,TAU,32,COLORS[0],3)
		draw_arc(map_pos+Vector2(watching().x,watching().z)*zoom,7,0,TAU,24,Color.WHITE,1.6)
	else: draw_arc(map_pos,16,0,TAU,32,COLORS[0],2)
	for box in state.boxes:
		if not box.taken: draw_circle(map_pos+Vector2(box.x,box.z)*zoom,3.5 if forest else 6,GOLD)
	for b in state.bugs: draw_circle(map_pos+Vector2(b.x,b.z)*zoom,6 if b.kind==3 else 3,Color("ff6457"))
	for member in state.players:
		if rivals and (member.out or (member.team!=my_unit.team and pos(member).distance_to(pos(watching()))>17)): continue
		draw_circle(map_pos+Vector2(member.x,member.z)*zoom,5,RED if rivals and member.team!=my_unit.team else COLORS[int(member.id)%3])
	if rivals:
		for d in state.drops: draw_circle(map_pos+Vector2(d.x,d.z)*zoom,4,PAPER)
	draw_rect(quit_rect(),INK)
	var action="Exit" if ended else "Confirm?" if asking else "Leave"
	if forest and ended and onboard() and not banked: action="Discard?" if asking else "Retry"
	label_at(quit_rect().get_center()+Vector2(0,7),action,PAPER,20)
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
		label_at(trigger+Vector2(0,8),"POP" if junior else "FIRE",GOLD,24)
	var hint="Hold Fire to target nearby bugs" if pad.mobile else "WASD to move    •    Hold left click to fire"
	if bots: hint="Hold Fire to target AI squirrels" if pad.mobile else "WASD to move   •   Hold left click to fire"
	if forest: hint="Gold • supplies     Green • extraction     White • you" if state.step>150 else hint
	if forest and phase=="hold": hint="Stay inside the marked ring to save your loot"
	elif phase=="hold": hint="At least one living scout must be inside at pickup"
	if my_unit.hp<=0: hint="Downed   •   A teammate can revive you in 2s"
	if rivals and not my_unit.hp:
		hint="Eliminated • Host must stay until pickup" if my_unit.out else "Revive within %ds"%ceili(my_unit.bleed/20.0)
	if bots:
		if my_unit.out: hint="Watching your partner   •   Keep the game open"
		elif my_unit.hp>0 and state.step>150: hint="Stay inside the blue circle   •   Gold dots are optional supplies"
		if state.timer<=0: hint="No safe ground   •   Everyone takes damage"
	if ended: hint="Use Exit to return to the title"
	if asking: hint="Confirm to leave   •   Unsaved loot will be lost"
	if junior:
		hint="Left thumb to run   •   Hold POP to blow bubbles" if pad.mobile else "WASD to run   •   Hold left click to blow bubbles"
		if phase=="recover" and state.step>120: hint="Follow the gold dots on your map"
		if asking: hint="Tap again to head home"
		if ended: hint="Choose Exit to visit your treehouse"
		label_at(Vector2(x,size.y-60),"Bubble sling   •   Unlimited bubbles",GOLD,20)
	else: label_at(Vector2(x,size.y-60),"RELOADING" if my_unit.reload else "%d / %d   •   %s"%[my_unit.ammo,my_unit.get("mag",18),Catalog.title(my_unit.get("gun","Rifle"))],GOLD,20)
	label_at(Vector2(x,size.y-28),hint)
	if ended:
		draw_rect(Rect2(x-256,size.y*.5-60,512,120),INK)
		label_at(Vector2(x,size.y*.5),goal,GOLD,32)
		var summary=receipt if forest else "%d bugs defeated"%state.kills
		if junior: summary="★  One star for your treehouse!" if phase=="won" else "Your gear is safe. Try another hunt!"
		label_at(Vector2(x,size.y*.5+33),summary)

func finished():
	if state.get("phase","") in ["won","lost"]: return true
	if state.get("field",false) and my_unit and not watching_end:
		if my_unit.get("boarded",false): return true
		if my_unit.out:
			return state.raid or not state.players.any(func(p): return p.team==my_unit.team and p.hp>0)
	return false

func start_match(snapshot,slot):
	state=snapshot
	me=slot
	panel_open=false
	summary=false
	last_left=snapshot.left
	watching_end=false
	winner=false
	payout=""
	cargo.clear()
	previous_bag=[]
	bots=true
	rivals=true
	banked=false
	asking=false
	last=-1
	receipt=""
	notice_until=0
	main.match_active=true
	main.home.hide()
	main.home.find_children("*","WorldEnvironment",false,false)[0].environment=null
	arena=preload("res://scripts/game/standing.gd").new()
	main.add_child(arena)
	main.raid=arena
	arena.setup(self,main.profile,snapshot)
	forest=arena.forest
	if arena.showdown: arena.position_duelist(collision_map())
	clock=arena.clock
	lens=arena.player.camera
	main.hud.raid=arena
	main.menus.profile=arena.profile
	main.apply_options()
	if me==0 and bridge: bridge.terrain(JSON.stringify(arena.terrain() if arena.field else collision_map()))
	if arena.field: field_crates()
	else: setup_props(state.boxes.size())
	show()
	match_frame(snapshot)
	if not finished(): main.menus.change("")

func match_frame(snapshot):
	state=snapshot
	begin_snapshot(state.step)
	for p in state.players:
		if int(p.id)==me: my_unit=p
	arena.sync_frame(snapshot)
	if arena.field: field_crates()
	for i in crates.size():
		var crate=crates[i]
		var place=pos(state.boxes[i])
		if crate.position!=place:
			crate.position=place
			crate.reset_physics_interpolation()
		if crate.visible==state.boxes[i].taken: crate.visible=not state.boxes[i].taken
	rival_cargo()
	if main.menus.state=="Crate":
		main.menus.Salvage.update_network(main.menus)
	if arena.field:
		if last_left>3 and state.left<=3 and not state.raid: main.sfx.play("boss")
		last_left=state.left
		if finished() and not banked: award_field()
	if finished():
		if main.menus.state!="": main.menus.change("")
		main.hud.hide()
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		queue_redraw()
	elif main.menus.state=="":
		main.hud.visible=my_unit.hp>0
		main.hud.queue_redraw()

func leave_match():
	if bridge: bridge.leave()
	finish_match()
	waiting=false

func finish_match():
	var data=arena.profile.data
	for key in ["options","camera","auto_fire","auto_sprint"]:
		main.profile.data[key]=data[key]
	main.profile.save()
	main.menus.profile=main.profile
	main.match_active=false
	main.hud.raid=null
	main.raid=null
	cargo.clear()
	cleanup()
	main.apply_options()

func draw_match():
	var x=size.x*.5
	if arena.field and finished():
		draw_results()
		return
	if finished():
		var title="Victory!" if state.phase=="won" else "Draw" if state.draw else "Team eliminated"
		draw_rect(Rect2(x-256,size.y*.5-60,512,120),INK)
		label_at(Vector2(x,size.y*.5),title,GOLD,32)
		label_at(Vector2(x,size.y*.5+33),receipt)
		draw_rect(quit_rect(),INK)
		label_at(quit_rect().get_center()+Vector2(0,7),"Retry" if onboard() and not banked else "Exit")
		return
	if main.menus.state!="": return
	if arena.riding:
		arena.drop_map.draw(self)
		return
	lens=arena.watch_camera if my_unit.out or my_unit.get("boarded",false) else arena.player.camera
	if not arena.evacuation: draw_boundary(watching())
	if arena.field: draw_field()
	for t in traces:
		if not lens.is_position_behind(t[0]) and not lens.is_position_behind(t[1]):
			draw_line(lens.unproject_position(t[0]),lens.unproject_position(t[1]),GOLD,2,true)
	for p in state.players:
		if p.id==me or p.out or p.get("boarded",false): continue
		var point=arena.units[int(p.id)].position+Vector3.UP*2.25
		if lens.is_position_behind(point): continue
		if p.team!=my_unit.team and (point.distance_to(lens.global_position)>23 or arena.blocked(lens.global_position,point)): continue
		var tag=p.get("name","AI") if p.team!=my_unit.team else "PARTNER   %d"%p.hp
		if not p.hp: tag="DOWN" if p.bot else "REVIVE %d%%"%int(p.revive*50)
		label_at(lens.unproject_position(point),tag,RED if p.team!=my_unit.team else COLORS[0],16)
	if my_unit.hp<=0 and not arena.field:
		label_at(Vector2(x,70),"Watching your partner" if my_unit.out else "Down   •   Partner can revive you for %ds"%ceili(my_unit.bleed/20.0),GOLD,23)
	elif state.step<notice_until: label_at(Vector2(x,103),notice)

const RANKS=["Peanut","Chestnut","Bronze Acorn","Silver Acorn","Golden Acorn","Diamond Acorn","King of the Canopy","Absolutely Nuts"]
func field_crates():
	for i in state.boxes.size():
		var b=state.boxes[i]
		# Mixed crates can lose either stack first. Rebuild the lid and tag
		# only on a stock change, preserving the shared box index.
		var count=b.stock.size() if b.has("stock") else 1
		if i<crates.size():
			if b.taken or not b.has("stock") or count==crates[i].get_meta("stacks"): continue
			crates[i].queue_free()
		var id=FINDS[int(b.item)]
		var m=Carve.new()
		Woodland.crate(m,Vector3.ZERO)
		var gun_case=not state.raid and id in Catalog.GUNS
		if gun_case:
			# Gold lid and a contrasting rifle badge on both long faces.
			m.block(Vector3(0,.81,0),Vector3(1.26,.11,.94),"ffcf34")
			for face in [-1,1]:
				var badge=Vector3(0,.43,face*.51)
				m.block(badge,Vector3(.95,.4,.04),"103b3c")
				var front=badge+Vector3(0,.04,face*.03)
				m.block(front,Vector3(.73,.075,.03),"ffdf65")
				m.block(front+Vector3(-.29,-.04,0),Vector3(.17,.13,.03),"ffdf65")
				m.block(front+Vector3(-.07,-.09,0),Vector3(.085,.15,.03),"ffdf65")
				m.block(front+Vector3(.02,.065,0),Vector3(.14,.065,.03),"ffdf65")
		var node=m.attach(arena)
		var tint=Catalog.color(id)
		var title=Catalog.tier(id)+"  •  "+Catalog.title(id)
		if gun_case:
			title="GUN BOX  •  "+Catalog.title(id)
			tint=GOLD
		if b.has("alarm"):
			arena.sites.bands(node)
			title="ALARM   •   "+Catalog.title(id)
			tint=RED
		if b.get("relic",false):
			title="Mythic cache   •   "+Catalog.title(id)
			tint=Color("ff5588")
			var crown=Carve.new()
			for spoke in 5:
				var axis=Vector3.RIGHT.rotated(Vector3.UP,spoke*TAU/5)
				crown.beam(axis*.3+Vector3.UP,axis*.43+Vector3.UP*1.44,.17,.02,"ffcd23",6)
			crown.attach(node)
		if id in Catalog.GUNS:
			title+="  %d dmg"%Catalog.GUNS[id].damage
		if count>1: title+="   +%d"%(count-1)
		arena.world.label(node,title,tint,1.58)
		node.set_meta("stacks",count)
		if i<crates.size(): crates[i]=node
		else: crates.append(node)

func headline():
	if state.raid: return "EXTRACTION    •    %d finds    •    %d downs"%[my_unit.bag.size(),my_unit.frags]
	var next=state.rounds[int(state.stage)]
	var line="Closing" if state.elapsed>=next.start else "Moves"
	var t=(next.end if line=="Closing" else next.start)-state.elapsed
	return "%d teams   •   %d KOs   •   %s %ds"%[state.left,my_unit.kills,line,maxi(0,ceili(t))]

func map_overlay(ui,center,scale_map,chart):
	if not state.raid:
		var b=state.rounds[int(state.stage)]
		ui.draw_arc(center+Vector2(b.x,b.z)*scale_map,maxf(1,b.r*scale_map),0,TAU,96,GOLD,3)
	for i in state.flights.size():
		var exit=state.flights[i]
		if arena.levels.layer(pos(exit))!=chart: continue
		var closed=exit.open>state.elapsed or state.elapsed+exit.wait>exit.close
		var locked=arena.flight_locked(i)
		var caption="closed" if closed else ("Battery needed" if i==3 else "Seeds needed") if locked else "%ds"%ceili(exit.close-state.elapsed-exit.wait)
		if exit.due: caption="INBOUND"
		ui.text_at(center+Vector2(exit.x,exit.z)*scale_map,"◆ "+exit.name+"  "+caption,GOLD if exit.due else (RED if closed or locked else COLORS[0]),15,true)
	for e in state.events:
		if chart==0 and e.at-state.elapsed<20 and state.elapsed-e.at<35:
			ui.text_at(center+Vector2(e.x,e.z)*scale_map,"★ "+e.name,GOLD,18,true)
	for q in state.players:
		if q.team==my_unit.team and not q.out and arena.levels.layer(pos(q))==chart:
			ui.draw_circle(center+Vector2(q.x,q.z)*scale_map,6,COLORS[0])

func award_field():
	var profile=main.profile
	var before=profile.data.duplicate(true)
	winner=onboard()
	var xp=10+int(my_unit.kills)*12+int(my_unit.revives)*8+(40 if winner else 0)
	var coins=15+int(my_unit.kills)*5 if winner else 0
	if winner:
		for id in cargo:
			var recovered=mini(cargo[id],arena.profile.bag.get(id,0)+arena.profile.secure.get(id,0))
			if recovered>0: Catalog.add(profile.data.stash,id,recovered)
	if not state.raid and not arena.showdown:
		if winner: profile.data.wins+=1
		profile.data.league=maxi(0,profile.data.league+int(my_unit.kills)*3+(24 if winner else (6 if my_unit.place<=3 else -4)))
	profile.data.xp+=xp
	profile.data.coins+=coins
	if not profile.save():
		profile.data=before
		payout="Save failed   •   Retry"
		return
	banked=true
	stamp=Time.get_ticks_msec()
	payout="+%d XP    •    +%d acorns"%[xp,coins]
	if not state.raid:
		payout+="    •    "+RANKS[mini(7,profile.data.league/100)]
		if winner and profile.data.wins==1: payout+="    •    Pin earned"
	if winner:
		main.sfx.play("confirm")
		var m=Carve.new()
		m.oval(Vector3.UP*2.52,Vector3(.36,.51,.36),"ffbd13")
		m.oval(Vector3.UP*2.84,Vector3(.45,.21,.45),"fff598")
		m.beam(Vector3.UP*2.9,Vector3(.12,3.2,0),.093,.071,"7e4521")
		m.beam(Vector3.DOWN*.46,Vector3.ZERO,1.25,1.07,"74331d")
		m.attach(arena,arena.player.position)
		arena.watch_camera.current=true
		arena.watch_camera.position=arena.player.position+Vector3(0,2.2,-5)
		arena.watch_camera.look_at(arena.player.position+Vector3.UP*1.4)

func report_box():
	return Rect2(size.x*.5-108,size.y*.5+202,216,50)

func menu_button(i):
	return Rect2(size.x*.5-330+i*166,size.y*.5+135,158,49)

func ping_box(i):
	if i<0: return Rect2(size.x*.5-69,46,138,43)
	return Rect2(size.x*.5-218+i%2*220,size.y*.5-142+i/2*57,215,52)

func radio_box():
	return Rect2(size.x*.5-218,size.y*.5+150,435,45)

func radio_status():
	if not state.raid or not OS.has_feature("web"): return ""
	return str(bridge.radioStatus())

func field_input(event):
	var click=(event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed
	var key=event is InputEventKey and event.pressed and not event.echo
	if finished():
		if not click and not (key and event.keycode==KEY_ESCAPE): return true
		var host_lock=me==0 and state.phase=="standing" and state.players.any(func(p): return not p.bot and p.id!=me and not p.out and not p.get("boarded",false))
		if click and OS.has_feature("web") and report_box().has_point(event.position): main.menus.beta_report()
		elif click and menu_button(1).has_point(event.position): summary=not summary
		elif click and menu_button(2).has_point(event.position) and state.phase=="standing":
			watching_end=true
			main.menus.change("")
		elif click and menu_button(0).has_point(event.position) and not host_lock:
			if not banked: award_field()
			else:
				var solo_duel=arena.showdown and state.players.any(func(p): return p.bot)
				var raid_again=state.raid
				leave_match()
				if solo_duel:
					waiting=true
					bridge.retryShowdown()
				elif raid_again: lobby()
				else: patrol()
		elif not host_lock and (key or menu_button(3).has_point(event.position)):
			leave_match()
		return true
	if arena.riding:
		return arena.drop_map.handle(self,event)
	if watching_end and ((click and ping_box(-1).has_point(event.position)) or (key and event.keycode==KEY_P)):
		watching_end=false
		return true
	if watching_end:
		if click or (key and event.keycode==KEY_SPACE): arena.witness+=1
		return true
	if (key and event.keycode==KEY_P) or (click and ping_box(-1).has_point(event.position)):
		panel_open=not panel_open
		main.controls.reset()
		if not main.controls.mobile: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if panel_open else Input.MOUSE_MODE_CAPTURED
		return true
	if panel_open and click:
		if radio_box().has_point(event.position) and radio_status()!="":
			bridge.radio()
			return true
		for i in SIGNAL_NAMES.size():
			if ping_box(i).has_point(event.position): bridge.command("ping",i)
		panel_open=false
		if not main.controls.mobile: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		return true
	return panel_open

func draw_field():
	var x=size.x*.5
	var me3=arena.player.position
	var panel=ping_box(-1)
	draw_rect(panel,INK)
	label_at(panel.get_center()+Vector2(0,6),"Results" if watching_end else "Signal   P",GOLD,16)
	var mic=radio_status()
	if mic.begins_with("Mic on"): label_at(Vector2(x+155,74),mic,GOLD,16)
	if panel_open:
		if mic!="":
			draw_rect(radio_box(),INK)
			label_at(radio_box().get_center()+Vector2(0,6),("Turn mic off" if mic.begins_with("Mic on") else mic)+"   •   Private pair within 22m",PAPER,16)
		for i in SIGNAL_NAMES.size():
			draw_rect(ping_box(i),INK)
			label_at(ping_box(i).get_center()+Vector2(0,6),SIGNAL_NAMES[i],PAPER,17)
	for i in state.feed.size():
		label_at(Vector2(size.x-211,112+i*23),state.feed[i].text,GOLD,16)
	var idx=0
	for p in state.players:
		if p.team==my_unit.team and p.id!=me:
			label_at(Vector2(132,263+idx*23),p.name+"   "+("Safe" if p.get("boarded",false) else "%d HP"%p.hp),COLORS[0],17)
			idx+=1
	for pin in state.pings:
		if pin.team!=my_unit.team and (not state.raid or pos(pin).distance_to(me3)>22): continue
		var mark=pos(pin)+Vector3.UP*3.5
		var at=Vector2(x,size.y*.5)
		if not lens.is_position_behind(mark): at=lens.unproject_position(mark)
		at=at.clamp(Vector2(100,160),size-Vector2(100,120))
		label_at(at,SIGNAL_NAMES[int(pin.kind)]+"  %dm"%me3.distance_to(mark),COLORS[0],19)
	if arena.showdown:
		var warning=state.events.any(func(e): return state.elapsed-e.at>=10 and state.elapsed-e.at<24)
		label_at(Vector2(x,129),"MOWER   •   Dodge the centre lane!" if warning else "1v1 SHOWDOWN   •   "+RaidClock.stamp(ceili(state.timer)),RED if warning else GOLD,19)
	elif my_unit.airborne: label_at(Vector2(x,129),"EAGLE DROP   •   JUMP to glide   •   %ds"%ceili(16-state.elapsed),GOLD,21)
	elif my_unit.hp<=0:
		label_at(Vector2(x,135),"Spectating   •   Tap to switch   •   P for results" if watching_end else "Spectating your partner" if my_unit.out else "Crawl to your partner   •   %ds"%ceili(my_unit.bleed/20.0),GOLD,21)
	elif not main.hud.guide.is_empty():
		var guide=main.hud.guide
		var line=guide.label+("  •  %dm"%guide.distance if guide.has("distance") else "")
		if not state.raid and state.left<=3: line="FINAL %d  •  "%state.left+line
		# The zone warning already explains unsafe ground.
		if guide.kind!="danger" or guide.label.begins_with("Lift"):
			label_at(Vector2(x,116),line,GOLD if guide.kind=="loot" else COLORS[0],17)
			if guide.detail!="" and guide.kind!="danger": label_at(Vector2(x,136),guide.detail,PAPER,15)
	elif not state.raid and state.left<=3: label_at(Vector2(x,125),"FINAL %d"%state.left,GOLD,24)

func draw_results():
	var center=size*.5
	if winner:
		var t=(Time.get_ticks_msec()-stamp)*.006
		arena.player.model.rotation.y=PI+.38*sin(t)
		arena.player.model.position.y=.22*abs(sin(t))
		arena.player.model.rotation.z=.19*sin(t)
	var title="EXTRACTED" if state.raid and winner else "ABSOLUTELY NUTS!" if winner else "DRAW" if state.draw else "LEFT BEHIND" if state.raid else "TEAM ELIMINATED"
	if arena.showdown: title="DRAW" if state.draw else "SHOWDOWN WON" if winner else "SHOWDOWN LOST"
	draw_rect(Rect2(center-Vector2(350,171),Vector2(700,86)),INK)
	label_at(center-Vector2(0,132),title,GOLD,32)
	label_at(center-Vector2(0,102),payout,PAPER,18)
	if summary or not winner:
		draw_rect(Rect2(center-Vector2(350,80),Vector2(700,171)),INK)
		var score="Raid" if state.raid else "#%d"%my_unit.place
		label_at(center+Vector2(0,-47),"%s   •   %d eliminations   •   %d assists   •   %d damage"%[score,my_unit.kills,my_unit.assists,my_unit.damage],GOLD,20)
		label_at(center+Vector2(0,-6),"%d headshots    •    %d revives    •    %d m travelled"%[my_unit.headshots,my_unit.revives,my_unit.walk],PAPER,18)
		label_at(center+Vector2(0,42),"%d finds    •    %s survived"%[my_unit.get("finds",my_unit.bag.size()),RaidClock.stamp(my_unit.get("backAt",state.elapsed))],PAPER,18)
	var lock=me==0 and state.phase=="standing" and state.players.any(func(p): return not p.bot and p.id!=me and not p.out and not p.get("boarded",false))
	if OS.has_feature("web"):
		draw_rect(report_box(),INK)
		label_at(report_box().get_center()+Vector2(0,6),"Beta feedback",GOLD,18)
	if lock: label_at(center+Vector2(0,116),"Hosting • stay until the other players finish",GOLD,18)
	for i in 4:
		if i==2 and state.phase!="standing" or lock and i in [0,3]: continue
		draw_rect(menu_button(i),INK)
		label_at(menu_button(i).get_center()+Vector2(0,7),["Play again" if banked else "Retry save","Stats","Spectate","Home"][i],GOLD,18)
	queue_redraw()
