extends Node3D
const F=preload("res://scripts/art/fauna.gd")
const DARK="34243e"
const CREAM="fff2ce"
const RUST="ed5828"
const GOLD="ffb426"
var sting=0.0
var kind
var body
var limbs=[]
var tail
var clock=0.0

func build(id,_tint):
	kind=id
	match kind:
		"Fox": fox()
		"Owl": owl()
		"Viper": viper()

func fox():
	var m=Carve.new()
	m.oval(Vector3(0,.45,.11),Vector3(.315,.325,.61),RUST,14,8)
	m.oval(Vector3(0,.44,-.298),Vector3(.287,.34,.264),CREAM)
	m.oval(Vector3(0,.72,-.41),Vector3(.402,.342,.336),RUST,14,8)
	for s in [-1,1]:
		var ear=Vector3(s*.235,.897,-.4)
		var tip=ear+Vector3(s*.147,.403,.036)
		F.sweep(m,[ear,ear.lerp(tip,.54),tip],[.184,.111,0],DARK)
		m.beam(ear+Vector3.FORWARD*.071,tip+Vector3.DOWN*.076,.136,0,RUST)
		m.beam(ear+Vector3.FORWARD*.128,tip+Vector3(0,-.102,-.06),.105,.004,"ffaf87")
		for i in 3:
			var cheek=Vector3(.177*s,.591-i*.031,-.586)
			var end=Vector3((.518-i*.044)*s,.74-i*.105,-.381)
			F.sweep(m,[cheek,cheek.lerp(end,.41),end],[.129,.104,0],CREAM)
			m.beam(Vector3(.105*s,.49,-.436),Vector3((.086+i*.081)*s,.126+i*.051,-.406),.107,0,CREAM)
		for z in [-.32,.44]:
			var leg=Carve.new()
			var knee=Vector3(0,-.188,.068 if z<0 else -.075)
			var heel=Vector3(0,-.364,.042)
			F.sweep(leg,[Vector3.ZERO,knee,heel],[.119,.106,.067],RUST)
			leg.beam(knee,heel,.106,.083,DARK)
			leg.oval(Vector3(0,-.394,-.028),Vector3(.102,.077,.138),DARK)
			for i in [-1,0,1]:
				leg.oval(Vector3(i*.053,-.414,-.106),Vector3(.041,.048,.062),"4a2934",7,4)
			limbs.append(leg.attach(self,Vector3(s*.188,.47,z)))
		var eye=Vector3(.167*s,.747,-.681)
		F.eye(m,eye,.099,s,"51cea9",true,true)
		F.brow(m,eye,.105,s,"52222c")
		m.oval(Vector3(.123*s,.56,-.717),Vector3(.139,.061,.084),DARK,8,5,-s*.32)
		m.beam(Vector3(.13*s,.572,-.781),Vector3(.13*s,.488,-.781),.03,0,CREAM,6)
		m.oval(Vector3(.095*s,.603,-.736),Vector3(.141,.079,.134),CREAM)
	m.beam(Vector3(0,.667,-.593),Vector3(0,.589,-.89),.129,.069,"fa8138")
	m.oval(Vector3(0,.605,-.9),Vector3(.1,.078,.088),DARK)
	m.oval(Vector3(-.027,.641,-.961),Vector3(.028,.016,.014),"ffede8",7,4)
	body=m.attach(self)
	m=Carve.new()
	var root=Vector3.ZERO
	var middle=Vector3(.013,.244,.622)
	var joint=Vector3(-.021,.443,.816)
	var tip=Vector3(.038,.784,1.13)
	F.sweep(m,[root,Vector3(0,.072,.344),middle,joint],[.1,.205,.274,.228],RUST,12)
	F.sweep(m,[middle,joint,joint.lerp(tip,.55)+Vector3.BACK*.048,tip],[.145,.235,.166,0],CREAM,12)
	for j in 7:
		var offset=Vector3.RIGHT.rotated((tip-middle).normalized(),TAU*j/7)
		m.beam(middle+offset*.184,joint+offset*.219+Vector3.BACK*.134,.096,0,RUST)
	tail=m.attach(self,Vector3(0,.49,.49))

func owl():
	var m=Carve.new()
	m.oval(Vector3(0,.43,.09),Vector3(.348,.45,.366),"703335",12,8)
	m.oval(Vector3(0,.39,-.126),Vector3(.3,.348,.218),CREAM)
	for i in range(-2,3):
		F.feather(m,Vector3(0,.362,.186),Vector3(i*.087,.178,.776-abs(i)*.056),.107,"532637")
	m.oval(Vector3(0,.78,-.13),Vector3(.474,.39,.39),"804232",14,8)
	for s in [-1,1]:
		m.oval(Vector3(.192*s,.756,-.394),Vector3(.249,.278,.125),CREAM)
		for i in 3:
			var root=Vector3(s*(.19+.074*i),.906-.064*i,-.266)
			m.beam(root,root+Vector3(.32*s,.379-i*.096,.143),.17,.003,"532637" if i%2==0 else "ba6331",6)
			var spot=Vector3(.105*s,.461-.098*i,-.31+.011*i)
			m.beam(spot+Vector3(.035*s,.025,0),spot+Vector3(-.01*s,-.067,0),.04,0,"ac552c",6)
			var paw=Vector3(.14*s+.049*(i-1),.137,-.102)
			var knuckle=paw+Vector3(.017*(i-1),-.071,-.11)
			F.sweep(m,[paw+Vector3.BACK*.128,paw,knuckle],[.041,.049,.036],GOLD)
			m.beam(knuckle,knuckle+Vector3(0,-.087,-.021),.04,0,DARK)
		var eye=Vector3(.184*s,.767,-.49)
		F.eye(m,eye,.152,s,GOLD)
		F.brow(m,eye,.162,s,DARK)
		F.brow(m,eye+Vector3(0,.038,.018),.161,s,"ffdfa5")
		var wing=Carve.new()
		wing.oval(Vector3(.42*s,.023,.023),Vector3(.617,.148,.335),"965235")
		for j in 8:
			var base=Vector3((.65-.08*j)*s,0,-.17+.053*j)
			var tip=Vector3(s*(1.63-.137*j),-.105,.092+.107*j)
			F.feather(wing,base,tip,.149,DARK if j%2 else "542733")
			F.feather(wing,base+Vector3.UP*.047,tip*.803+Vector3.UP*.094,.142,"edb369")
			F.feather(wing,base+Vector3.UP*.093,tip*.672+Vector3.UP*.128,.125,"9e4c2c" if j%2 else "79373a")
		limbs.append(wing.attach(self,Vector3(.18*s,.59,0)))
	m.oval(Vector3(0,.585,-.502),Vector3(.081,.094,.097),DARK)
	F.sweep(m,[Vector3(0,.706,-.463),Vector3(0,.692,-.609),Vector3(0,.564,-.659)],[.082,.087,0],GOLD)
	body=m.attach(self)

func viper():
	var m=Carve.new()
	F.sweep(m,[Vector3(0,.132,.218),Vector3(0,.343,.087),Vector3(0,.565,-.064),Vector3(0,.727,-.099)],
		[.219,.201,.173,.175],"188855",11)
	for i in 5:
		m.oval(Vector3(0,.186+i*.078,-.025-i*.055),Vector3(.131,.059,.093),"f7e268",9,4)
	m.oval(Vector3(0,.698,-.14),Vector3(.371,.241,.381),"45bf51",14,8)
	m.oval(Vector3(0,.515,-.304),Vector3(.248,.076,.274),"ffec86")
	m.oval(Vector3(0,.559,-.319),Vector3(.26,.065,.273),"651839")
	m.oval(Vector3(0,.662,-.377),Vector3(.263,.102,.221),"93da39")
	for s in [-1,1]:
		m.oval(Vector3(.068*s,.688,-.587),Vector3(.021,.028,.012),DARK,7,4,s*.3)
		m.beam(Vector3(.151*s,.61,-.542),Vector3(.143*s,.456,-.588),.045,0,CREAM)
		m.beam(Vector3(0,.54,-.71),Vector3(.068*s,.551,-.856),.019,.002,"ff427f")
		var eye=Vector3(.219*s,.761,-.404)
		F.eye(m,eye,.099,s,"ffcb2b",true)
		F.brow(m,eye,.103,s,"135936")
		for i in 3:
			m.oval(Vector3(.317*s,.699,-.29+i*.119),Vector3(.051,.048,.069),"147751",7,4)
	m.beam(Vector3(0,.541,-.46),Vector3(0,.54,-.724),.026,.018,"ff427f")
	body=m.attach(self)
	for i in 11:
		var segment=Carve.new()
		var r=.216-.014*i
		segment.oval(Vector3.ZERO,Vector3(r,r,.229),"177649" if i%2 else "2abc58",10,6)
		segment.oval(Vector3.DOWN*r*.357,Vector3(r*.95,r*.66,.217),"ffee78",9,5)
		for s in [-1,1]:
			segment.beam(Vector3(0,r*.971,-.053),Vector3(s*r*.895,r*.457,.059),r*.231,.002,"0c573c",5)
		limbs.append(segment.attach(self,Vector3(0,r,.13+i*.158)))
	pose(0,0,"idle")

func pose(dt,speed,mode):
	clock+=dt
	sting=move_toward(sting,0,dt*5)
	body.rotation.x=.43*sting+(.37 if mode=="warn" else .043*sin(clock*5))
	match kind:
		"Fox":
			var gait=sin(clock*13)*clampf(speed*.14,0,.69)
			for j in 4: limbs[j].rotation.x=gait*(1 if j in [0,3] else -1)
			tail.rotation.y=.44*sin(clock*4)
			body.position.y=abs(gait)*.108
		"Owl":
			for j in 2: limbs[j].rotation.z=(1 if j else -1)*(.92 if mode=="warn" else .63*sin(clock*8))
		"Viper":
			for j in limbs.size(): limbs[j].position.x=.27*sin(clock*5-j*.67)*minf(1,j*.35)
