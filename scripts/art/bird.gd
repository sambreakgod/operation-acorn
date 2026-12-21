extends Node3D
var wings=[]
var time=0.0
var talons=[]
var grip=0.0

func _ready():
	var m=Carve.new()
	m.oval(Vector3.ZERO,Vector3(.85,.84,1.54),"704332",14)
	m.oval(Vector3(0,-.23,-.44),Vector3(.76,.68,1.13),"d99e62")
	m.oval(Vector3(0,.45,-1.15),Vector3(.744,.733,.74),"fff0ca",14)
	m.beam(Vector3(0,.32,-1.69),Vector3(0,.29,-2.37),.316,.092,"ffb12d")
	m.beam(Vector3(0,.29,-2.37),Vector3(0,.01,-2.32),.098,.006,"cb6922")
	for i in range(-3,4):
		m.beam(Vector3.ZERO,Vector3(i*.229,-.1,2.61-abs(i)*.163),.19,.126,"483039")
	for s in [-1,1]:
		m.oval(Vector3(.402*s,.54,-1.702),Vector3(.131,.152,.139),"211621")
		m.beam(Vector3(.21*s,.631,-1.799),Vector3(.651*s,.841,-1.41),.131,.071,"dbc499")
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
		wing.oval(Vector3(s*1.39,.1,0),Vector3(1.783,.276,.947),"614036",12)
		for i in 13:
			var root=Vector3(s*(.16+.198*i),0,.21)
			var end=Vector3(s*(.38+.342*i),-.13,1.59-i*.125)
			wing.beam(root,end,.252,.076,"312330" if i%2 else "49303a")
			wing.beam(root,end*.72+Vector3.UP*.158,.24,.093,"b77545")
		wings.append(wing.attach(self,Vector3(s*.38,.24,0)))
	m.attach(self)
	clasp(0)

func clasp(amount):
	grip=clampf(amount,0,1)
	for i in talons.size():
		talons[i].rotation.x=lerpf(-.62,.18,grip)*(1 if i%2 else -1)

func approach(pad,scout,left,dt):
	# Bank into the ring, brake and extend both feet for the final metre.
	var bank=smoothstep(.3,4.8,left)
	var close=1-smoothstep(0,1.7,left)
	position=pad.lerp(scout,close)
	position+=Vector3(sin(left*.65)*bank*4.1,3.12+left*.5+bank*1.85,-left*2.05)
	rotation.z=.37*sin(left*1.26)*bank
	rotation.x=.31*bank-.19*sin(PI*close)
	flap(dt*(1.0+.6*close))

func flap(dt):
	time+=dt
	wings[0].rotation.z=sin(time*8)*.81
	wings[1].rotation.z=-wings[0].rotation.z
