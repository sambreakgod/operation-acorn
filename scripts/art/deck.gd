extends Node3D

const NAMES=["Gear room","Traders","Missions","Upgrades","Practice","Oakwood"]
const PAGES=["Storage","Trading post","Contracts","Construction","Practice","Deploy"]
const COLORS=["24c7b9","fa6344","ffc22e","7487f6","ec5474","15c392"]
const WOOD="824338"
const RIM="ffc666"
var runners=[]
var vendor
var owl
var sign
var range_marker
var shade

static func station(i):
	return Vector3((i-2.5)*3,0,-2.6)

func build(rooms,data):
	var trim=Profile.Lockers.THEMES[data.trim]
	for i in (2 if "Courier loft" in rooms else 1):
		var runner=preload("res://scenes/squirrel.tscn").instantiate()
		add_child(runner)
		runner.build("Black" if i else "Red","Sling")
		runner.scale=Vector3.ONE*.78
		runners.append(runner)
	var m=Carve.new()
	var rng=RandomNumberGenerator.new()
	rng.seed=407
	for i in 36:
		var p=Vector3((i-17.5)*.54,-.18,.15)
		m.block(p,Vector3(.536,.36,10.6),["be693e","c97740","d68149","b86035"][rng.randi()%4])
		for z in [-4.7,.2,5.0]:
			m.beam(p+Vector3.BACK*z,p+Vector3(0,.19,z),.037,.037,"723b36",6)
	for side in [-1,1]:
		for i in 7:
			var p=Vector3(side*9.44,0,-4.9+i*1.67)
			m.beam(p,p+Vector3.UP*1.24,.136,.112,WOOD)
			if i<6: m.beam(p+Vector3.UP,p+Vector3(0,1,1.67),.074,.069,RIM)
		var tree=MeshInstance3D.new()
		tree.mesh=Woodland.oak(1)
		add_child(tree)
		tree.position=Vector3(side*10,-6,-6)
		tree.scale=Vector3(1.65,1,1.65)
	# Low branches frame the edges of the platform.
	for i in 24:
		var p=Vector3(i-12,-2.9 if i%2 else -3.1,7.5)
		m.oval(p,Vector3(1.84,1.64,1.36),["37a168","78bf33","b9df28"][i%3],8,5)
		var q=Vector3(i-12,-1.74,-7.6)
		m.oval(q,Vector3(1.97,1.93,1.86),["ffb12c","f5852d","ffd53a"][i%3],9,5)
	for i in 19:
		var p=Vector3(i-9,0,-4.86)
		m.beam(p,p+Vector3.UP*1.44,.11,.102,WOOD)
		for y in [.55,1.37]:
			if i<18: m.beam(p+Vector3.UP*y,p+Vector3(1,y,0),.08,.08,WOOD)
	for i in NAMES.size():
		var p=station(i)
		var color=trim if i in [0,3,5] else COLORS[i]
		m.oval(p+Vector3.UP*.015,Vector3(1.37,.034,.96),"884038",14,4)
		# Painted runner, brass studs and a pair of floor chevrons.
		m.block(p+Vector3(0,.014,1.46),Vector3(2.31,.032,2.45),color)
		for side in [-1,1]:
			m.block(p+Vector3(side*1.03,.039,1.47),Vector3(.043,.009,2.26),"fff0ab")
			m.beam(p+Vector3(0,.052,2.12),p+Vector3(side*.29,.052,2.33),.048,.046,"fff7c6")
		match i:
			0:
				# Recessed timber locker with owned weapons and armoured chest.
				for j in 7:
					m.block(p+Vector3((j-3)*.36,1.22,-.55),Vector3(.35,2.44,.18),WOOD if j%2 else "984c2b")
				for s in [-1,1]:
					m.block(p+Vector3(1.19*s,1.22,0),Vector3(.17,2.44,1.29),WOOD)
					Woodland.crate(m,p+Vector3(s*.55,0,.21))
				m.block(p+Vector3(0,2.48,-.34),Vector3(2.74,.17,.64),color)
				m.block(p+Vector3(0,.82,0),Vector3(2.47,.13,1.24),RIM)
				display_gear(data,p,m,trim)
				preload("res://scripts/art/forest_gear.gd").grenade().attach(self,p+Vector3(.75,1.15,.34))
			1:
				for side in [-1,1]:
					var post=p+Vector3(1.18*side,0,-.34)
					m.beam(post,post+Vector3.UP*2.55,.079,.079,WOOD)
				for j in 9:
					var cloth=p+Vector3((j-4)*.297,2.51,-.26)
					var stripe=color if j%2==0 else "fff2c1"
					m.block(cloth,Vector3(.3,.106,1.71),stripe,Vector3(.19,0,0))
					m.oval(cloth+Vector3(0,-.17,.8),Vector3(.16,.18,.08),stripe,7,4)
				m.block(p+Vector3(0,.49,.58),Vector3(2.45,.98,.64),WOOD)
				m.block(p+Vector3(0,1,.58),Vector3(2.56,.12,.72),RIM)
				for j in 4:
					var a=p+Vector3(-.86+j*.56,1.18,.61)
					m.oval(a,Vector3(.126,.166,.125),RIM)
					m.oval(a+Vector3.UP*.12,Vector3(.144,.085,.14),WOOD)
				vendor=preload("res://scenes/squirrel.tscn").instantiate()
				add_child(vendor)
				vendor.build("Grey","Sling")
				vendor.gun.hide()
				vendor.position=p+Vector3.UP*.17
				vendor.rotation.y=PI
			2:
				for side in [-1,1]:
					var base=p+Vector3.RIGHT*side*.99
					m.beam(base,base+Vector3.UP*2.32,.098,.088,WOOD)
				m.block(p+Vector3.UP*1.49,Vector3(2.57,1.62,.19),WOOD)
				for j in 3:
					var a=p+Vector3((j-1)*.74,1.47,.125)
					m.block(a,Vector3(.68,1.04,.042),"fff4bd",Vector3(0,0,.1*(j-1)))
					m.oval(a+Vector3(0,.33,.046),Vector3.ONE*.084,color)
					for k in 3: m.block(a+Vector3(0,.1-k*.173,.036),Vector3(.45,.044,.024),WOOD)
			3:
				trophies(data,p,m,trim)
				m.block(p+Vector3.UP*.55,Vector3(2.38,1.1,1),WOOD)
				m.block(p+Vector3.UP*1.13,Vector3(2.59,.15,1.09),RIM)
				for j in 4:
					var a=p+Vector3(-.84+j*.56,1.22,.12)
					m.beam(a,a+Vector3.UP*.64,.055,.058,WOOD)
					m.block(a+Vector3.UP*.65,Vector3(.52,.29,.32),RIM if j<rooms.size() else "637596")
					m.oval(a+Vector3(0,-.53,.416),Vector3.ONE*.126,"60ffbc" if j<rooms.size() else color)
			4:
				var marker=Carve.new()
				marker.beam(p,p+Vector3.UP*1.49,.15,.116,WOOD)
				for j in 5:
					var c=p+Vector3(0,1.44,j*.063)
					marker.beam(c,c+Vector3.BACK*.065,1-j*.192,1-j*.192,color if j%2==0 else "fffada",24)
				range_marker=marker.attach(self)
			5:
				m.beam(p,p+Vector3.UP*1.32,.15,.131,WOOD)
				m.beam(p+Vector3(-1,1.3,0),p+Vector3(1,1.3,0),.121,.113,RIM)
				owl=preload("res://scenes/bird.tscn").instantiate()
				add_child(owl)
				owl.position=p+Vector3.UP*1.74
				owl.rotation.y=PI
				owl.scale=Vector3.ONE*.305
	if "Courier loft" in rooms:
		Facilities.loft(m,Vector3(8.82,0,-1.23))
	for i in 38:
		var p=Vector3((i-19)*.5,3.3+.32*cos(i*PI/6),-4.5)
		var q=Vector3(p.x+.5,3.3+.32*cos((i+1)*PI/6),p.z)
		m.beam(p,q,.025,.025,"3d2742",5)
		m.oval(p-Vector3.UP*.097,Vector3(.115,.17,.113),"fff893" if i%2 else "ffac3c",7,4)
	m.attach(self)
	var shadow=Carve.new()
	shadow.oval(Vector3.ZERO,Vector3(.65,.013,.4),"783d3d",14,4)
	shade=shadow.attach(self)
	var target=Carve.new()
	for j in 5:
		var a=Vector3(0,0,j*.035)
		target.beam(a,a+Vector3.BACK*.036,.72-j*.14,.72-j*.14,"f03350" if j%2==0 else "fffce3",28)
	sign=target.attach(self)
	sign.rotation.x=-.63
	sign.hide()

func display_gear(d,p,m,trim):
	var guns=[]
	for bag in [d.kit]+d.lockers+[d.stash]:
		for id in bag:
			if id in Catalog.GUNS and id not in guns: guns.append(id)
	if guns.is_empty(): guns.append("Sling")
	for j in mini(2,guns.size()):
		var rack=preload("res://scripts/art/weapon.gd").build(guns[j],{}).attach(self,p+Vector3(.48,1.36+j*.65,.44))
		rack.rotation.y=PI*.5
		rack.rotation.x=.14
		rack.scale=Vector3.ONE*(.82 if guns[j]=="Bow" else 1.26)
	for j in d.lockers.size():
		var a=p+Vector3((j-1)*.76,.39,.73)
		m.block(a,Vector3(.71,.68,.18),trim)
		m.block(a+Vector3.BACK*.1,Vector3(.43,.09,.085),RIM)
		m.oval(a+Vector3(0,.17,.1),Vector3.ONE*.063,"ffdb64" if d.lockers[j] else WOOD)

func trophies(d,p,m,trim):
	var counts=[d.stats.escapes,d.stats.kills,d.stats.queens]
	for s in [-1,1]:
		m.block(p+Vector3(s*1.19,1.81,.56),Vector3(.13,1.31,.22),WOOD)
	m.block(p+Vector3(0,2.49,.56),Vector3(2.59,.15,.52),trim)
	for j in 3:
		var a=p+Vector3((j-1)*.77,1.26,.57)
		var tone=["51eaca","ffb42f","ed73ff"][j] if counts[j]>0 else "567080"
		m.beam(a,a+Vector3.UP*.12,.31,.26,WOOD)
		m.beam(a+Vector3.UP*.12,a+Vector3.UP*.48,.15,.076,tone)
		m.beam(a+Vector3.UP*.41,a+Vector3.UP*.84,.112,.32,tone,10)
		for s in [-1,1]:
			m.beam(a+Vector3(s*.13,.47,0),a+Vector3(s*.36,.79,0),.052,.04,tone)
		if counts[j]>0: m.oval(a+Vector3.UP*.96,Vector3(.15,.18,.15),tone)

func deliver(dt,t):
	for i in runners.size():
		var runner=runners[i]
		var phase=t*.44+i*PI
		var speed=cos(phase)*3.13
		runner.position=Vector3(sin(phase)*7.1,.04,1.16+i*2.37)
		runner.rotation.y=lerp_angle(runner.rotation.y,-signf(speed)*PI*.5 if absf(speed)>.54 else 0.0,1-exp(-9*dt))
		runner.pose(dt,absf(speed))
		runner.gun.hide()
