extends RefCounted

const GOLD="ffbf29"
const TEAL="087478"
const WOOD="703437"
var rooms=[]
var focus
var priority=randi_range(0,1)
var deadline=180.0
var night_rush=false
var announced=false
var warning=false
var calls=Oakwood.CALLSIGNS.duplicate()
var responder
var pulse=false
var flare_node

func build(w):
	for i in Oakwood.DENS.size():
		var name=Oakwood.DENS.keys()[i]
		var center=Oakwood.DENS[name]
		var base=Oakwood.at(center)
		var face=base+Vector3(0,0,-3.2)
		var m=Carve.new()
		var top=base+Vector3(0,4.94,-8)
		w.solid(top,Vector3(12,2.92,5))
		m.block(top,Vector3(12,2.92,5),"9a492f")
		m.block(top+Vector3.UP*1.48,Vector3(12,.27,5),"8abb38")
		for side in [-1,1]:
			var jamb=face+Vector3(side*2.92,1.7,0)
			m.block(jamb,Vector3(3.5,3.65,.4),WOOD)
			w.solid(jamb,Vector3(3.5,3.65,.4))
			for j in 5:
				m.block(jamb+Vector3(side*(j-2)*.65,0,.23),Vector3(.59,3.5,.12),"b26031")
			var wall=base+Vector3(side*2.97,1.64,-6)
			m.block(wall,Vector3(.36,3.65,6),WOOD)
			w.solid(wall,Vector3(.36,3.65,6))
			for j in 6:
				var lamp=wall+Vector3(-side*.28,1.06,j-2.5)
				m.oval(lamp,Vector3(.16,.3,.18),"ffdc63",6,4)
			for j in 3:
				var pile=base+Vector3(side*2.22,.05,-5-j)
				m.beam(pile,pile+Vector3.UP*(.4+j*.24),.46,.39,GOLD,10)
		var rear=base+Vector3(0,1.64,-8.65)
		m.block(rear,Vector3(6,3.65,.4),TEAL)
		w.solid(rear,Vector3(6,3.65,.4),true,"metal")
		preload("res://scripts/art/landmark_houses.gd").vault(m,face)
		m.attach(w,Vector3.ZERO,0).material_override=w.weather
		var door=w.solid(face+Vector3.UP*1.65,Vector3(2.44,3.7,.37),false,"metal")
		var panel=Carve.new()
		for j in 6:
			panel.block(Vector3((j-2.5)*.4,0,0),Vector3(.398,3.7,.4),TEAL if j%2 else "14888b")
		for j in [-1,1]:
			panel.block(Vector3(0,j*1.23,.22),Vector3(2.4,.18,.13),GOLD)
			for x in [-1,1]: panel.oval(Vector3(x*.93,j*1.23,.31),Vector3.ONE*.08,WOOD)
		panel.beam(Vector3.BACK*.223,Vector3.BACK*.281,.69,.67,WOOD,16)
		panel.beam(Vector3.BACK*.276,Vector3.BACK*.35,.595,.543,GOLD,16)
		for j in 8:
			var pin=Vector3.RIGHT.rotated(Vector3.BACK,TAU*j/8)*.453
			panel.oval(pin+Vector3.BACK*.356,Vector3(.046,.046,.031),"ffef95",6,4)
		panel.oval(Vector3(0,.12,.36),Vector3(.14,.14,.05),WOOD)
		panel.block(Vector3(0,-.1,.37),Vector3(.12,.4,.07),WOOD)
		panel.attach(door)
		var point=Oakwood.at(center+Vector2([-2,2].pick_random(),20))
		var stand=Carve.new()
		stand.beam(Vector3.DOWN*.34,Vector3.UP*.72,.43,.33,WOOD,10)
		stand.beam(Vector3.UP*.72,Vector3.UP*.84,.48,.53,TEAL,10)
		stand.attach(w,point,55)
		var key=Carve.new()
		for j in 12:
			var d=Vector3.UP.rotated(Vector3.BACK,j*TAU/12)*.24
			key.beam(d,d.rotated(Vector3.BACK,TAU/12),.067,.067,GOLD,6)
		key.beam(Vector3.DOWN*.22,Vector3.DOWN*.97,.068,.068,GOLD)
		for y in [.72,.9]: key.beam(Vector3.DOWN*y,Vector3(.22,-y,0),.065,.065,GOLD)
		var token=key.attach(w,point+Vector3.UP*2,50)
		var label=Label3D.new()
		label.text=name.to_upper()+" KEY"
		label.font_size=36
		label.outline_size=9
		label.modulate=Color(GOLD)
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.visibility_range_end=21
		token.add_child(label)
		label.position.y=.59
		rooms.append({"name":name,"door":door,"face":face,"point":point,"base":base,"key":token,"held":false,"open":false})

func prompt(p):
	focus=null
	for room in rooms:
		if room.open: continue
		if not room.held and p.distance_to(room.point)<2.1:
			focus=room
			return "Take "+room.name+" key"
		var offset=p-room.face
		if absf(offset.x)<1.72 and absf(offset.y)<1.5 and offset.z>0 and offset.z<1.94:
			focus=room
			return "Unlock vault" if room.held else "Key in village market"
	return ""

func interact(r):
	var room=focus
	if not room or prompt(r.player.position)=="" or not is_same(room,focus): return
	focus=null
	if not room.held:
		if r.player.position.distance_to(room.point)>=2.1:
			r.message("Follow K on the map to the market")
			return
		room.held=true
		room.key.queue_free()
		r.sound.play("loot")
		r.message(room.name+" key   •   Go down the ramp, past the alarm chest")
		return
	room.open=true
	room.held=false
	room.door.collision_layer=0
	var tw=r.create_tween()
	tw.tween_property(room.door,"position:y",room.door.position.y+3.8,.64).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(room.door.queue_free)
	var bounty=is_same(rooms[priority],room) and r.clock.elapsed<deadline
	var loot={"Amber":1,"Acorns":55,"Sight":1,"Seeds":35}
	loot[["Rifle","Tactical","Precision"].pick_random()]=1
	if bounty:
		loot["Royal resin"]=1
		if night_rush: loot["Royal"]=1
		loot.Acorns+=65
	r.forest.cache(room.base+Vector3(0,.14,-6.9),loot,room.name+" vault")
	r.forest.caches.back().vault=true
	r.forest.glow(room.base+Vector3(0,2.3,-6.2),"ffcb57",6)
	r.sound.play("call")
	var pad=Oakwood.at(Oakwood.flat(room.base)+Vector2(1,26))
	r.forest.beacons.append(Woodland.beacon().attach(r.forest,pad))
	r.forest.glow(pad+Vector3.UP*2,"4effb6",7)
	calls.append(room.name)
	r.noise(room.point,38)
	r.profile.report.vaults+=1
	r.message(("Rush bonus inside" if bounty else "Vault unlocked")+"   •   Village pickup online")

func tick(r):
	var t=r.clock.elapsed
	for room in rooms:
		if not room.open and not room.held:
			room.key.rotation.y=t*2
			room.key.position.y=room.point.y+2.02+.09*sin(t*3)
	if not night_rush and t>=r.clock.dusk:
		night_rush=true
		priority=1-priority
		if rooms[priority].open: priority=1-priority
		deadline=r.clock.night
		announced=false
		warning=false
	var chosen=rooms[priority]
	if not announced and t>=7:
		announced=true
		if not chosen.open and t<deadline and r.clock.beacon<0:
			r.message(chosen.name+" vault rush   •   K on map   •   "+RaidClock.stamp(deadline-t)+" left")
	if not warning and t>=deadline-30:
		warning=true
		if not chosen.open and t<deadline and r.clock.beacon<0:
			r.message(chosen.name+"   •   "+str(ceili(deadline-t))+"s to unlock bonus loot")
	if flare_node:
		if r.clock.beacon<0:
			flare_node.queue_free()
			flare_node=null
		else:
			var left=r.clock.arrival-t
			flare_node.rotation.y=t*2
			flare_node.position.y=r.forest.beacons[r.clock.beacon].position.y+2.7+.16*sin(t*5)
			if not pulse and left<24:
				pulse=true
				var pad=r.forest.beacons[r.clock.beacon].position
				r.noise(pad,52)
				r.sound.play("boss",.52)
				if is_instance_valid(responder) and not responder.dead:
					responder.investigate(pad)
					r.message(responder.kind+" responding   •   Watch the tree line")

func defend_village(r,pad):
	pulse=false
	responder=null
	if r.clock.beacon<(6 if r.rescue else Oakwood.EXITS.size()): return
	var flare=Carve.new()
	for j in 3:
		var d=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/3)
		flare.beam(d*.5,d*.86+Vector3.UP*.66,.12,.025,"ff6633")
		flare.oval(d*.9+Vector3.UP*.88,Vector3.ONE*.12,GOLD)
	flare_node=flare.attach(r,pad+Vector3.UP*2.7)
	for u in r.enemies:
		if not u.dead and u.kind in ["Fox","Owl"] and u.position.distance_to(pad)<34 and not u.seen:
			responder=u
			break
	if not responder and r.enemies.size()<r.ambient_limit():
		for side in [-1,1]:
			var pos=Oakwood.at(Oakwood.flat(pad)+Vector2(side*17,3))
			if r.blocked(pos+Vector3.UP*.15,pos+Vector3.UP*3): continue
			responder=r.spawn("Fox",pos+Vector3.UP*.3)
			break
	if responder: responder.investigate(pad)
