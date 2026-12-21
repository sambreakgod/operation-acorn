extends Node3D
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

func eyes(m,p,r,colour):
	for s in [-1,1]:
		var a=Vector3(s*p.x,p.y,p.z)
		m.oval(a,Vector3.ONE*r,DARK,10,5)
		m.oval(a+Vector3.FORWARD*r*.39,Vector3.ONE*r*.78,colour,9,4)
		m.oval(a+Vector3.FORWARD*r*.88,Vector3(.27,.68,.28)*r,DARK,7,4)
		m.oval(a+Vector3(.18,.3,-1.13)*r,Vector3.ONE*r*.15,"ffffff",6,3)
		m.beam(a+Vector3(-.79*s,.57,-.79)*r,a+Vector3(1.21*s,1.31,-.49)*r,r*.32,r*.13,DARK,6)

func fox():
	var m=Carve.new()
	m.oval(Vector3(0,.45,.11),Vector3(.315,.32,.61),RUST,12,6)
	m.oval(Vector3(0,.44,-.31),Vector3(.29,.32,.27),CREAM)
	m.oval(Vector3(0,.72,-.41),Vector3(.396,.33,.32),RUST,12,7)
	for s in [-1,1]:
		var ear=Vector3(s*.25,.92,-.4)
		var tip=ear+Vector3(s*.11,.35,.03)
		m.beam(ear,tip,.172,.005,DARK,5)
		m.beam(ear+Vector3.FORWARD*.086,tip+Vector3.DOWN*.08,.102,.004,"ffac78",5)
		m.beam(Vector3(0,.56,-.64),Vector3(.47*s,.64,-.31),.145,.006,CREAM)
		for z in [-.32,.44]:
			var leg=Carve.new()
			leg.beam(Vector3.ZERO,Vector3.DOWN*.27,.103,.072,RUST)
			leg.beam(Vector3.DOWN*.25,Vector3.DOWN*.41,.073,.055,DARK)
			leg.oval(Vector3(0,-.41,-.031),Vector3(.081,.061,.122),DARK)
			limbs.append(leg.attach(self,Vector3(s*.188,.47,z)))
	m.beam(Vector3(0,.62,-.57),Vector3(0,.56,-.906),.17,.069,"ffaf58")
	m.oval(Vector3(0,.566,-.9),Vector3(.092,.071,.085),DARK)
	eyes(m,Vector3(.154,.746,-.674),.087,"a2e4bf")
	body=m.attach(self)
	m=Carve.new()
	m.beam(Vector3.ZERO,Vector3(0,.22,.64),.114,.247,RUST,10)
	m.beam(Vector3(0,.22,.64),Vector3(0,.57,1.12),.247,.012,CREAM,10)
	tail=m.attach(self,Vector3(0,.49,.49))

func owl():
	var m=Carve.new()
	m.oval(Vector3(0,.43,.09),Vector3(.34,.45,.36),"733d39",12)
	m.oval(Vector3(0,.41,-.13),Vector3(.285,.32,.215),"edb369")
	m.oval(Vector3(0,.78,-.13),Vector3(.47,.38,.39),"633847",12)
	for s in [-1,1]:
		m.oval(Vector3(.19*s,.756,-.394),Vector3(.236,.266,.119),CREAM)
		m.beam(Vector3(.27*s,1,-.14),Vector3(.5*s,1.26,-.11),.17,.005,"542f47",6)
		for j in 3:
			var paw=Vector3(.135*s+.045*(j-1),.14,-.14)
			m.beam(paw,paw+Vector3(0,-.14,-.09),.038,.009,GOLD)
		var wing=Carve.new()
		wing.oval(Vector3(.4*s,0,.04),Vector3(.614,.119,.34),"965235")
		for j in 7:
			var a=Vector3(.1*s*j,.019,-.12+j*.046)
			var tip=Vector3(s*(1.56-.12*j),-.12,.16+.094*j)
			wing.beam(a,tip,.134,.021,DARK if j%2 else "a65b37",6)
			wing.beam(a,tip*.65+Vector3.UP*.053,.13,.048,"f1bf75",6)
		limbs.append(wing.attach(self,Vector3(.18*s,.59,0)))
	m.beam(Vector3(0,.73,-.49),Vector3(0,.546,-.616),.089,.003,GOLD,5)
	eyes(m,Vector3(.185,.774,-.511),.139,GOLD)
	body=m.attach(self)

func viper():
	var m=Carve.new()
	m.beam(Vector3(0,.13,.16),Vector3(0,.68,-.07),.21,.156,"23857d")
	m.oval(Vector3(0,.68,-.14),Vector3(.339,.211,.381),"41b477",10,6)
	m.oval(Vector3(0,.6,-.26),Vector3(.284,.12,.29),"eaea98")
	for s in [-1,1]:
		m.beam(Vector3(.132*s,.58,-.47),Vector3(.13*s,.426,-.502),.045,.003,CREAM)
		m.beam(Vector3(0,.531,-.599),Vector3(.062*s,.56,-.727),.019,.002,"ff427f")
	m.beam(Vector3(0,.534,-.46),Vector3(0,.531,-.614),.026,.018,"ff427f")
	eyes(m,Vector3(.194,.736,-.405),.081,"ffcb2b")
	body=m.attach(self)
	for i in 11:
		var segment=Carve.new()
		var r=.216-.014*i
		segment.oval(Vector3.ZERO,Vector3(r,r,.229),"146171" if i%3 else "5bd178",8,4)
		segment.oval(Vector3.UP*r*.89,Vector3(.105,.04,.099),GOLD if i%3==0 else "229480",5,3)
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
