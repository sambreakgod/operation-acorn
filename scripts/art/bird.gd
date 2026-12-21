extends Node3D
const F=preload("res://scripts/art/fauna.gd")
var wings=[]
var time=0.0
var talons=[]
var grip=0.0

func _ready():
	var m=Carve.new()
	m.oval(Vector3.ZERO,Vector3(.85,.84,1.54),"58272a",14,8)
	m.oval(Vector3(0,-.23,-.44),Vector3(.76,.68,1.13),"ab522b",12,8)
	m.oval(Vector3(0,.45,-1.15),Vector3(.774,.757,.74),"fff9de",16,10)
	F.sweep(m,[Vector3(0,.29,-1.671),Vector3(0,.319,-1.973),Vector3(0,.29,-2.241),
		Vector3(0,.16,-2.392),Vector3(0,-.031,-2.34)],[.248,.28,.192,.116,0],"ffb121",10)
	m.beam(Vector3(0,.168,-1.752),Vector3(0,.112,-2.283),.226,.047,"e47a16")
	for i in range(-3,4):
		var end=Vector3(i*.229,-.1,2.61-abs(i)*.163)
		F.feather(m,Vector3(0,.042,.562),end,.241,"ffdda4")
		F.feather(m,Vector3(0,.081,.588),end*.898,.246,"483039")
	harness(m)
	for s in [-1,1]:
		var eye=Vector3(.408*s,.541,-1.723)
		F.eye(m,eye,.172,s,"ffad1f")
		F.brow(m,eye,.183,s,"75412a")
		F.brow(m,eye+Vector3(0,.039,-.008),.191,s,"fff7db")
		m.oval(Vector3(.188*s,.438,-2.108),Vector3(.038,.031,.052),"7d381b",7,4)
		m.beam(Vector3(s*.267,.199,-1.859),Vector3(s*.114,.137,-2.344),.034,.013,"723221",6)
		for j in 9:
			var a=(j-4)*.357
			var nape=Vector3(.62*s*cos(a),.411+.63*sin(a),-1.151)
			var offset=Vector3(.263*s*cos(a),.247*sin(a)-.151,.682+.086*(j%2))
			F.sweep(m,[nape,nape+offset*.441,nape+offset],[.211,.186,0],"fff7db" if j%2 else "ffe5ae")
			var base=nape+Vector3(0,-.04,-.238)
			m.beam(base,base+offset+Vector3.DOWN*.199,.171,.004,"ffefc3",7)
		var ankle=Vector3(.49*s,-1.13,-.18)
		m.beam(Vector3(.39*s,0,0),ankle,.175,.117,"ffac28")
		m.oval(ankle,Vector3(.17,.11,.14),"ffa419")
		for direction in [-1,1]:
			var claw=Carve.new()
			for j in [-1,0,1]:
				var joint=Vector3(j*.097,-.18,direction*.16)
				claw.beam(Vector3(j*.062,0,0),joint,.064,.051,"f59b26")
				claw.beam(joint,Vector3(j*.106,-.31,direction*.049),.055,.005,"301e35")
			talons.append(claw.attach(self,ankle))
		var wing=Carve.new()
		wing.oval(Vector3(s*1.39,.1,0),Vector3(1.783,.276,.947),"67342e",14,8)
		for i in 13:
			var base=Vector3(s*(.174+.184*i),.01,.16-.046*i)
			var end=Vector3(s*(.381+.344*i),-.178+.002*i*i,1.617-.141*i)
			F.feather(wing,base,end,.262,"302034" if i%2 else "512b36")
			F.feather(wing,base+Vector3.UP*.089,end*.827+Vector3.UP*.073,.241,"b87141" if i%2 else "d48a46")
			F.feather(wing,base+Vector3.UP*.174,end*.723+Vector3.UP*.198,.22,"773129" if i%2 else "91462c")
		for j in 10:
			var x=.56+j*.297
			var stripe=Vector3(s*x,-.112,-.542+.063*x)
			F.feather(wing,stripe,stripe+Vector3((.218+.04*j)*s,-.154,1.318-.075*j),.189,
				"e5a05b" if j%2 else "bb6935")
		wings.append(wing.attach(self,Vector3(s*.38,.24,0)))
	m.attach(self)
	clasp(0)

func harness(m):
	for s in [-1,1]:
		var strap=[Vector3(0,-.537,-1.435),Vector3(.478*s,-.393,-1.31),
			Vector3(.72*s,-.224,-.908),Vector3(.793*s,.23,-.387),Vector3(.389*s,.734,.063)]
		F.sweep(m,strap,[.109,.116,.119,.128,.101],"532731",8)
		for j in 4:
			var stud=strap[0].lerp(strap[1],.25*j)+Vector3.DOWN*.066+Vector3.FORWARD*.072
			m.oval(stud,Vector3.ONE*.031,"fac359",6,4)
	var pin=Vector3(0,-.536,-1.477)
	m.oval(pin,Vector3(.215,.218,.096),"ffbc34",12,6)
	m.oval(pin+Vector3.FORWARD*.042,Vector3(.172,.178,.079),"743726",12,6)
	m.oval(pin+Vector3(0,-.034,-.118),Vector3(.082,.104,.048),"ffa322")
	m.oval(pin+Vector3(0,.028,-.125),Vector3(.112,.054,.064),"ffec8c")
	m.beam(pin+Vector3(0,.044,-.124),pin+Vector3(.034,.136,-.115),.024,.014,"ffce62",6)

func clasp(amount):
	grip=clampf(amount,0,1)
	for i in talons.size():
		talons[i].rotation.x=lerpf(-.62,.18,grip)*(1 if i%2 else -1)

func approach(pad,scout,left,dt):
	# Bank into the ring, brake and extend both feet for the final metre.
	var bank=smoothstep(.3,4.8,left)
	var turn=smoothstep(1.6,10.0,left)*(1-smoothstep(10.0,21.0,left))
	var close=(1-smoothstep(0,1.7,left)) if pad.distance_to(scout)<=4 else 0.0
	position=pad.lerp(scout,close)
	position+=Vector3(sin(left*.65)*bank*4.1,3.12+left*.5+bank*1.85,-left*2.05)
	position+=Vector3(10*turn,4*turn,6*turn)
	rotation.y=PI-.62*turn
	rotation.z=.37*sin(left*1.26)*bank-.44*turn
	rotation.x=.31*bank-.19*sin(PI*close)
	flap(dt*(1.0+.6*close))

func flap(dt):
	time+=dt
	wings[0].rotation.z=sin(time*8)*.81
	wings[1].rotation.z=-wings[0].rotation.z
	for wing in wings: wing.rotation.x=.19*cos(time*8)
