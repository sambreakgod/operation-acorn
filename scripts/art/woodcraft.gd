extends RefCounted

const Forest=preload("res://scripts/art/forest_gear.gd")
const BARK="542a21"
const CUT="f1ae55"
const SAP="ffd445"
const VINE="8cbd35"
const CORD="f5d17c"
# Bark, exposed heartwood and the identifying leaf or sap colour.
const WOODS={
	"Thorn":["592343","b04456","a1fb64"],
	"Pistol":["914227","e98c3e","96d737"],
	"Rifle":["7e2210","f55b11","ffcc22"],
	"Scatter":["753622","cc662d","ffb43e"],
	"Launcher":["783d21","b87939","ff782c"],
	"Tactical":["393767","8466c9","49ecc2"],
	"Precision":["673448","ef7353","f5db56"],
	"Blaster":["3b4732","828f3d","5cfff5"],
	"Royal":["a75b16","ffaa20","ffe454"],
	"Cannon":["4e2844","a74d69","dc8aff"]
}

static func barrel(m,p,length,r,tone,wood):
	var tip=p+Vector3.FORWARD*length
	m.beam(p,tip,r*1.12,r,tone,10)
	for i in 6:
		var d=Vector3.UP.rotated(Vector3.BACK,i*TAU/6)
		m.beam(p+d*r*1.08,tip+d*r*.985,r*.105,r*.028,wood,4)
	m.beam(tip+Vector3.BACK*.056,tip,r*1.19,r*1.23,wood,10)
	m.beam(tip+Vector3.BACK*.065,tip+Vector3.FORWARD*.008,r*1.67,r*1.78,"ff730e",12)
	m.beam(tip+Vector3.FORWARD*.008,tip+Vector3.FORWARD*.01,r*1.44,r*1.44,"ffe167",12)
	m.beam(tip+Vector3.FORWARD*.011,tip+Vector3.FORWARD*.014,r*.79,r*.79,"351f16",10)

static func bind_vine(m,center,r,col):
	for i in 3:
		var p=center+Vector3.BACK*(i-1)*.024
		m.beam(p,p+Vector3.FORWARD*.021,r,r,col if i!=1 else Color(col).darkened(.18),10)

static func gun(m,id,length):
	var palette=WOODS[id]
	var bark=palette[0]
	var wood=palette[1]
	var accent=palette[2]
	var broad=id in ["Cannon","Launcher","Blaster"]
	var r=.156 if id=="Cannon" else (.119 if broad else .069)
	# A hand-carved stock, cut branch barrel and tied sapling grip.
	m.beam(Vector3(0,.104,.046),Vector3(0,.113,-.465),.132,.098,wood,10)
	for i in 6:
		var d=Vector3.UP.rotated(Vector3.BACK,i*TAU/6)
		m.beam(Vector3(0,.1,.027)+d*.127,Vector3(0,.11,-.41)+d*.091,.014,.006,bark,5)
	for i in 4:
		var a=Vector3(0,-.157+i*.034,-.105)
		m.beam(a,a+Vector3.UP*.028,.065,.066,VINE if i%2 else BARK)
	barrel(m,Vector3(0,.12,-.3),length-.1,r,bark,wood)
	bind_vine(m,Vector3(0,.11,-.245),.123,CORD)
	bind_vine(m,Vector3(0,.12,-length-.077),r*1.16,VINE)
	if id not in ["Pistol","Blaster","Launcher"]:
		m.beam(Vector3(0,.12,-.09),Vector3(0,.052,.31),.081,.124,bark)
		m.beam(Vector3(0,-.069,.32),Vector3(0,.162,.31),.072,.063,wood)
	if id in ["Rifle","Tactical","Royal"]:
		m.beam(Vector3(0,.07,-.36),Vector3(0,-.173,-.411),.083,.064,bark,7)
		for i in 3:
			m.oval(Vector3(0,.02-.055*i,-.359-i*.014),Vector3(.089,.019,.09),wood,8,4)
	match id:
		"Thorn":
			for s in [-1,1]:
				var root=Vector3(0,.12,-.8)
				var tip=root+Vector3(s*.47,.055,.31)
				m.beam(root,tip,.076,.023,bark,8)
				m.beam(tip,Vector3(0,.18,-.19),.012,.012,CORD,4)
				for j in 4:
					var q=root.lerp(tip,(j+1)*.2)
					m.beam(q,q+Vector3(.046*s,.06,-.161),.052,.002,accent,5)
			m.beam(Vector3(0,.12,-1.09),Vector3(0,.12,-1.32),.087,.002,accent,6)
		"Pistol":
			Forest.nut(m,Vector3(0,.189,-.135),.116)
		"Scatter":
			barrel(m,Vector3(0,-.013,-.32),length-.12,.06,bark,wood)
			for i in 5:
				for j in 6:
					var radial=Vector3.UP.rotated(Vector3.BACK,j*TAU/6+i*.52)
					m.oval(Vector3(0,.052,-.42-i*.064)+radial*.124,Vector3(.048,.053,.078),"b96029" if i%2 else "8e421d",6,4)
		"Precision":
			m.beam(Vector3(0,.13,-.29),Vector3(0,.32,-.29),.052,.06,bark)
			barrel(m,Vector3(0,.32,-.035),.6,.076,wood,bark)
			bind_vine(m,Vector3(0,.32,-.1),.095,CORD)
			m.oval(Vector3(0,.32,-.65),Vector3(.061,.061,.018),"6feeda")
		"Launcher":
			Forest.nut(m,Vector3(0,.252,-.359),.137)
			m.beam(Vector3(0,.12,-.54),Vector3(0,.12,-.69),.136,.19,wood)
		"Blaster","Cannon":
			for i in 4:
				var bud=Vector3(0,.12,-.37-i*(length-.32)/4)
				m.beam(bud,bud+Vector3.FORWARD*.05,r*1.18,r*1.18,accent,10)
			for side in [-1,1]:
				var cap=Vector3(side*.12,.275,-.22)
				m.beam(Vector3(0,.11,-.21),cap,.047,.061,"ffe3a6")
				m.oval(cap,Vector3(.125,.077,.135),accent)
				m.oval(cap+Vector3.UP*.068,Vector3(.044,.016,.057),"fff9c6")
		"Royal":
			for i in 5:
				var p=Vector3(0,.191,-.093-i*.061)
				m.beam(p,p+Vector3.UP*(.18 if i%2==0 else .105),.047,.005,SAP)
		"Tactical":
			for i in 5:
				var p=Vector3(0,.143,-.34-i*.067)
				m.beam(p,p+Vector3(0,.13,.067),.044,.002,accent,5)
		"Rifle":
			m.beam(Vector3(0,.115,-.39),Vector3(0,.216,-.78),.063,.029,wood)
			Forest.nut(m,Vector3(0,.231,-.485),.071)
	for s in [-1,1]:
		var base=Vector3(.094*s,.15,-.22)
		Forest.leaf(m,base,base+Vector3(.063*s,.131,.243),Vector3(.025*s,.061,-.017),accent)
		Forest.leaf(m,base,base+Vector3(.073*s,-.137,.154),Vector3(.021*s,.048,.046),VINE)
