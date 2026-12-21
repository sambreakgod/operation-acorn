extends Node3D
var hunter
var shell
var wings=[]
var legs=[]
var clock=0.0
var sting=0.0
var kick=0.0

func build(kind,tint):
	var m=Carve.new()
	var queen=kind=="Queen"
	var flying=kind in ["Mosquito","Dragonfly","Wasp","Hornet"]
	var spider=kind=="Spider"
	var beetle=kind in ["Stag","Ladybird"]
	var dark="201735"
	var dark_red="642344"
	var gold="ffca28"
	var abdomen=Vector3(.325,.292,.38) if not beetle else Vector3(.44,.433,.55)
	if flying: abdomen=Vector3(.138,.139,.55)
	if kind=="Stag": tint="6422ad"
	m.oval(Vector3(0,.33,.29),abdomen,tint,14,8)
	if beetle:
		for sign_x in [-1,1]:
			var plate=Vector3(.192*sign_x,.445,.325)
			m.oval(plate,Vector3(.248,.337,.509),tint,12,7)
			m.oval(plate+Vector3(.04*sign_x,.315,-.048),Vector3(.069,.017,.164),"9afaff" if kind=="Stag" else "ffedb3",9,5)
		m.beam(Vector3(0,.722,.059),Vector3(0,.718,.596),.024,.018,dark,5)
	m.oval(Vector3(0,.317,-.103),Vector3(.244,.216,.23),dark_red)
	m.oval(Vector3(0,.366,-.361),Vector3(.265,.219,.216),tint)
	if kind=="Ladybird":
		for i in 8:
			var p=Vector3(.3,.29,0).rotated(Vector3.UP,i*PI/4)
			m.oval(Vector3(0,.33,.29)+p,Vector3.ONE*.098,dark)
	if queen or kind in ["Mosquito","Dragonfly"]:
		for i in 4:
			m.oval(Vector3(0,.33,.19+i*.14),Vector3(.337,.31,.044)*(.47 if flying else 1.0),gold)
	if queen:
		for i in 7:
			var p=Vector3(.19,.485,0).rotated(Vector3.UP,i*TAU/7)+Vector3.FORWARD*.36
			m.beam(p,p+Vector3.UP*(.17+i%2*.08),.083,.003,gold)
	if kind in ["Mosquito","Dragonfly"]:
		m.beam(Vector3(0,.34,-.5),Vector3(0,.18,-.95),.045,.005,dark)
	for side in [-1,1]:
		var eye=Vector3(side*.13,.41,-.524)
		m.oval(eye,Vector3.ONE*(.142 if flying else .103),dark)
		m.oval(eye+Vector3.FORWARD*.046,Vector3(.055,.049,.056),"ffcf38")
		m.oval(eye+Vector3(.026,.044,-.091),Vector3.ONE*.026,"fffdea",6,4)
		m.beam(eye,Vector3(side*.29,.76,-.49),.024,.008,dark)
		var fang=Vector3(.181*side,.32,-.49)
		var tip=Vector3(.227*side,.3,-.686)
		if kind=="Stag": tip+=Vector3(0,.24,-.226)
		m.beam(fang,tip,.081,.053,dark)
		m.beam(tip,tip+Vector3(-.144*side,.06,-.1),.061,.004,"f1c48b")
		if flying or queen:
			var w=Carve.new()
			for i in 2:
				var end=Vector3(.96*side,.06,.52*i-.22)
				w.oval(end*.55,Vector3(.49,.032,.135),"9af5ff",8,4)
				w.beam(Vector3.ZERO,end,.036,.01,dark_red)
			wings.append(w.attach(self,Vector3(side*.06,.469,.053)))
		for j in (4 if spider else 3):
			var leg=Carve.new()
			var knee=Vector3(.34*side,.13,0)
			leg.beam(Vector3.ZERO,knee,.069,.046,dark)
			leg.beam(knee,Vector3(.49*side,-.266,(j-1)*.206),.058,.01,dark_red)
			legs.append(leg.attach(self,Vector3(.118*side,.27,(j-1)*.184)))
	if kind in ["Hornet","Wasp","Mantis","Centipede"]:
		hunter=preload("res://scripts/art/hunters.gd").new()
		hunter.build(self,m,kind,tint)
	shell=m.attach(self)

func pose(dt,speed,mode):
	clock+=dt
	if hunter: hunter.pose(clock,mode)
	sting=max(0,sting-dt*5)
	for i in wings.size(): wings[i].rotation.z=sin(clock*38)*.75*(1 if i==0 else -1)
	for i in legs.size(): legs[i].rotation.y=sin(clock*17+i*PI)*min(.38,speed*.14)
	shell.rotation.x=sting*.51+(.46 if mode=="warn" else .066*sin(clock*8))
	shell.position.y=.037*sin(clock*10)
