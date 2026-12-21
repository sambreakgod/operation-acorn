extends RefCounted
# Match-only scenery is deterministic on both peers. All positions are local
# to the same Oakwood root. A flare is keyed by pad, never by player.
const MAPS=["Oakwood","Amber Ridge","Frost Hollow"]
var springs=[]
var notices={}
var smoke={}
var jump_delay=0
var swarm
var marks=[]
var targets=[]
var last_buzz=-1
var cart
var passenger=false
var cart_from=0.0
var rolling={}

func label(parent,text,tint,height):
	var tag=Label3D.new()
	parent.add_child(tag)
	tag.text=text
	tag.font_size=47
	tag.outline_size=12
	tag.modulate=tint
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y=height
	tag.visibility_range_end=33
	return tag

# A first win earns the rucksack pin. Its enamel follows local league rank.
func badge(model,rank):
	var tint=["f5c472","ad5624","ea8a39","cedce0","ffd328","6ceeff","be87ff","ff5267"][rank]
	var pin=Carve.new()
	pin.oval(Vector3.ZERO,Vector3(.14,.17,.05),tint)
	pin.oval(Vector3.UP*.09,Vector3(.16,.07,.07),"613921")
	pin.beam(Vector3.UP*.11,Vector3(.045,.2,0),.024,.017,"fed785",6)
	if rank>=4:
		for side in [-1,1]:
			pin.beam(Vector3.ZERO,Vector3(.32*side,.12,0),.07,.018,tint)
	pin.attach(model,Vector3(0,.83,.652))

func build(r,s):
	var w=r.forest
	var index=int(s.map)
	r.location=MAPS[index]
	var tint=["ff5135","ffc025","57dfff"][index]
	for i in 8:
		var d=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8+index*.34)
		var p=Oakwood.at(Oakwood.flat(d)*(26+i%3*14))
		var cap=Carve.new()
		cap.beam(Vector3.ZERO,Vector3.UP*.74,.32,.19,"fff0b8")
		cap.oval(Vector3.UP*.76,Vector3(1.34,.47,1.34),tint)
		for j in 6:
			cap.oval(Vector3.RIGHT.rotated(Vector3.UP,j*TAU/6)*.76+Vector3.UP*1.13,Vector3(.16,.05,.16),"fffbea")
		cap.attach(w,p,58)
		springs.append(p)
		if not index: continue
		# Raised stepping stones on the ridge, staggered ice walls in the hollow.
		for j in 5:
			var at=Oakwood.at(Oakwood.flat(p+d*(4+j*3.2)))
			var dims=Vector3(3,1.5+j,3) if index==1 else Vector3(2.1,2.7+(i+j)%3,1.1)
			if index==2: at.z+=(-2 if j%2 else 2)
			var m=Carve.new()
			m.block(Vector3.ZERO,dims,"b54c21" if index==1 else "2482aa")
			m.block(Vector3.UP*dims.y*.48,Vector3(dims.x+.1,.24,dims.z+.1),"ffc637" if index==1 else "c3faff")
			at.y+=dims.y*.5-.2
			m.attach(w,at)
			w.solid(at,dims)
	for p in [Vector2(8,40),Vector2(-21,48),Vector2(39,-22),Vector2(-42,19),Vector2(1,-52)]:
		var base=Oakwood.at(p)
		var item=Carve.new()
		var hive=targets.size()%2==0
		for j in 6:
			var rad=.38+.32*sin(PI*j/5.0)
			item.oval(Vector3.UP*j*.18,Vector3(rad,.21,rad),"ffc125" if hive else "963f1b")
		item.oval(Vector3(0,.5,.62),Vector3(.17,.17,.12),"482027")
		var anchor=base+Vector3.UP*(2.9 if hive else 5.1)
		var body=w.solid(anchor,Vector2(.68,1.4),false)
		body.set_meta("hazard",targets.size())
		var mesh=item.attach(body,Vector3.DOWN*.45)
		label(mesh,"Hive" if hive else "Heavy acorn",Color("ffe49c"),1.6)
		targets.append(body)
	for loop in r.vines.loops:
		var knot=w.solid(loop.base+Vector3.UP*5.9,Vector2(.33,.76),false)
		knot.set_meta("hazard",targets.size())
		var grip=Carve.new()
		grip.oval(Vector3.ZERO,Vector3(.34,.44,.34),"ff6631")
		grip.attach(knot)
		targets.append(knot)
	for deck in r.levels.weak_decks:
		deck.set_meta("hazard",targets.size())
		label(deck,"Shoot the red planks",Color("ff975a"),1.75)
		targets.append(deck)
	var m=Carve.new()
	for i in 80:
		var a=TAU*i/80
		var d=Vector3(cos(a),0,sin(a))
		var point=d*(3+i%7)+Vector3.UP*((i*17)%47*.08)
		m.oval(point,Vector3(.105,.082,.14),"febe15",5,3)
		m.oval(point+Vector3.BACK*.07,Vector3(.096,.083,.06),"3f2133",5,3)
		for side in [-1,1]:
			m.oval(point+Vector3(side*.1,.09,0),Vector3(.11,.026,.1),"fffac6",4,3)
	swarm=m.attach(r)
	# The loaded ore cart shuttles between Salt Mine and Burrow Gate.
	var wagon=Carve.new()
	wagon.block(Vector3.UP*.28,Vector3(2.15,.26,1.64),"463938")
	for side in [-1,1]:
		wagon.block(Vector3(0,.58,side*.78),Vector3(2.1,.56,.11),"d66912")
		wagon.block(Vector3(0,.86,side*.78),Vector3(2.15,.09,.14),"ffd657")
		for end in [-1,1]:
			var axle=Vector3(.72*end,.22,.88*side)
			wagon.beam(axle,axle+Vector3.BACK*.17*side,.23,.23,"332538",10)
			wagon.oval(axle+Vector3.BACK*.17*side,Vector3(.09,.09,.06),"82ffe2",6,4)
	cart=wagon.attach(w,Vector3(-47,-20,57))
	label(cart,"Ore cart   •   Use to ride",Color("ffe49c"),1.67)
	for at in [Vector2(-35,-22),Vector2(24,32)]:
		var pod=Carve.new()
		for j in 6:
			for k in 7:
				var a=Vector3.RIGHT.rotated(Vector3.UP,k*TAU/7+j*.25)
				pod.oval(a*(.32+.23*sin(PI*j/5))+Vector3.UP*(j*.26-.57),Vector3(.23,.26,.23),"b95f24" if j%2 else "fba544",6,4)
		var shell=w.solid(Oakwood.at(at)+Vector3.UP*.85,Vector2(.78,1.8),false)
		shell.set_meta("hazard",targets.size())
		pod.attach(shell)
		label(shell,"Shoot to roll",Color("ffe49c"),1.5)
		targets.append(shell)

func ride(r,dt,c):
	if not passenger: return false
	if c.has("jump") or r.player.pain>0 or r.player.hp<=0 or r.clock.elapsed-cart_from>5.6 or r.squad.my_unit.get("snared",0)>r.squad.state.step:
		passenger=false
		r.player.velocity=Vector3.UP*4
		return false
	r.player.position=cart.position+Vector3.UP*.44
	r.player.velocity=Vector3.ZERO
	r.player.view(dt)
	r.prompt="Jump to leave the cart"
	return true

func bounce(r):
	if jump_delay>0:
		jump_delay-=1
		return
	for p in springs:
		if p.distance_to(r.player.position)<1.35 and r.player.velocity.y<=0:
			r.player.velocity.y=20
			jump_delay=25
			r.sound.play("zip")
			return

func flare(r,p,i):
	if smoke.has(i): return
	var m=Carve.new()
	for j in 24:
		var v=Vector3(.33*sin(j),j*.67,.32*cos(j))
		m.oval(v,Vector3.ONE*(.24+j*.045),"ff9049" if j%3 else "fe3639",6,4)
	smoke[i]=m.attach(r,p)

func clear_flare(i):
	if smoke.has(i):
		smoke[i].queue_free()
		smoke.erase(i)

func event_mesh(kind):
	var m=Carve.new()
	match kind:
		"Dog walker":
			m.oval(Vector3(0,1,0),Vector3(.68,.77,1.38),"ba5924")
			m.oval(Vector3(0,1.6,-1.1),Vector3(.74,.75,.75),"ed9e3b")
			m.oval(Vector3(0,1.4,-1.74),Vector3(.45,.31,.43),"fff4c5")
			m.oval(Vector3(0,1.51,-2.09),Vector3.ONE*.16,"33202a")
			for j in [-1,1]:
				m.oval(Vector3(.68*j,1.5,-1),Vector3(.29,.68,.32),"642423")
				m.oval(Vector3(.28*j,1.82,-1.73),Vector3.ONE*.1,"251a21")
				for k in [-1,1]: m.beam(Vector3(.41*j,1,.73*k),Vector3(.41*j,0,.73*k),.22,.18,"df7e3b")
		"Mower":
			m.block(Vector3.UP*.5,Vector3(3.7,.74,2.5),"f13533")
			m.block(Vector3.UP*1.11,Vector3(1.9,.65,1.77),"423a39")
			for j in [-1,1]:
				for k in [-1,1]:
					m.beam(Vector3(1.4*j,.42,k),Vector3(2.1*j,.42,k),.48,.48,"222334")
		"Timber": m.beam(Vector3(-6,.8,0),Vector3(6,.8,0),1.18,.38,"974427")
		"Ant invasion":
			for j in 12:
				var p=Vector3.RIGHT.rotated(Vector3.UP,j*2.4)*(j*.24)+Vector3.UP*.25
				for k in 3: m.oval(p+Vector3.BACK*k*.35,Vector3(.22,.23,.31),"842437")
		"Picnic":
			m.block(Vector3.ZERO,Vector3(6,.11,4),"ff4730")
			for j in 6: m.block(Vector3(j-2.5,.08,0),Vector3(.25,.05,4),"fff0b9")
		_:
			for j in 24:
				var rad=12 if kind=="Pest control" else 5
				var point=Vector3.RIGHT.rotated(Vector3.UP,j*2.4)*rad*(j%6+1)/6.0
				m.oval(point+Vector3.UP*(1+j%5),Vector3.ONE*(1.4 if rad==12 else .22),"a7cf42" if rad==12 else "ffb72b",6,4)
	return m

func frame(r,s,mine):
	cart.position.x=-28-19*cos(s.elapsed*PI/5.6)
	if not mine.hp: passenger=false
	for cone in s.get("cones",[]):
		var id=int(cone.id)
		if not rolling.has(id):
			var body=targets[id]
			body.collision_layer=0
			body.get_child(body.get_child_count()-1).hide()
			rolling[id]=body
		rolling[id].position=r.squad.pos(cone)+Vector3.UP*.84
		rolling[id].rotation.z=cone.x*1.3
	for i in s.get("broken",[]):
		if i>=targets.size() or not is_instance_valid(targets[int(i)]): continue
		if i>=14 and s.cones.any(func(cone): return cone.id==i): continue
		if i>=5 and i<12:
			var loop=r.vines.loops[int(i)-5]
			if is_same(r.vines.active,loop): r.vines.release(r.player,false)
			loop.cut=true
			loop.rope.hide()
		targets[int(i)].queue_free()
	for i in s.events.size():
		var e=s.events[i]
		if not e.get("active",false): continue
		if not notices.has(i):
			var n
			if e.name=="Hawk":
				n=preload("res://scenes/bird.tscn").instantiate()
				r.add_child(n)
			else: n=event_mesh(e.name).attach(r)
			label(n,e.name,Color("ffd133"),3)
			notices[i]=n
			r.sound.play("boss",.5)
		var node=notices[i]
		var age=s.elapsed-e.at
		node.visible=age<35
		if not node.visible: continue
		var at=r.squad.pos(e)
		if e.name=="Hawk":
			at.y+=2.4
			node.flap(.05)
		if e.name=="Dog walker" or e.name=="Hawk":
			var diff=node.position-at
			if diff.length()>.01: node.rotation.y=atan2(diff.x,diff.z)
		if e.name=="Timber": node.rotation.z=clampf(1-age*.5,0,1)*PI*.5
		node.position=at
	var p=r.player.position
	var gap=Vector2(mine.x-s.zone.x,mine.z-s.zone.z).length()-s.zone.r
	swarm.visible=not s.raid and gap> -7
	if swarm.visible:
		swarm.position=p
		swarm.rotate_y(.13)
		if last_buzz<s.step:
			last_buzz=s.step+10
			r.sound.play("buzz",.54)
