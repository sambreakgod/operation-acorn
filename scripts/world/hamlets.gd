extends RefCounted

# Seed houses, twin-door lodges and a timbered cellar below the hill.
const GOLD="ffc639"
const BEAM="703538"

# The new homes sit inside the existing clearings. Orient the two open
# doorways along Z so the host can use the same axis-aligned wall segments.
const LODGES=[Vector2(6,18),Vector2(-5,25)]
const Trim=preload("res://scripts/art/landmarks.gd")
const CAPS=[["c43b24","e3562a","f78227"],["11647b","148697","26aeab"]]

static func timber(w,m,p,q,size,col):
	w.solid(p+q,size)
	Trim.strap(m,q,size,col)

# Match both triangles of each two-metre terrain tile. A runner with no
# raised collision shape keeps the door thresholds and host heights intact.
static func tile_height(x,z):
	var a=floorf(x*.5)*2
	var b=floorf(z*.5)*2
	var dx=(x-a)*.5
	var dz=(z-b)*.5
	var height=Oakwood.height(a,b)*(1-maxf(dx,dz))+Oakwood.height(a+2,b+2)*minf(dx,dz)
	return height+Oakwood.height(a+2,b)*maxf(dx-dz,0)+Oakwood.height(a,b+2)*maxf(dz-dx,0)

static func runner(m,p,tone):
	var rows=[]
	for z in range(-5,6):
		var row=[]
		for x in range(-4,5):
			var v=Vector3(x*.5,0,z*.5)
			v.y=tile_height(p.x+v.x,p.z+v.z)-p.y+.029
			row.append(v)
		rows.append(row)
	for j in 10:
		for i in 8:
			var col="a65631" if j%2 else "bd6434"
			if i in [1,6]: col=GOLD
			if i in [2,3,4,5]:
				col=tone if (j+i)%2 else Color(tone).lightened(.16)
				if absf(i-3.5)+absf(j-4.5)==2: col="ffebaf"
			m.quad(rows[j][i],rows[j][i+1],rows[j+1][i+1],rows[j+1][i],col)

static func cap(w,m,p,palette):
	# Two continuous sloped colliders across the stepped rows of leaf tiles.
	for s in [-1,1]:
		var pitch=s*atan2(1.52,3)
		var middle=Vector3(0,4.21,s*1.5)
		w.solid(p+middle,Vector3(6.52,.28,3.44)).rotation.x=pitch
		Trim.strap(m,middle,Vector3(6.52,.28,3.44),BEAM,pitch)
		for row in 4:
			for i in 8:
				var z=.42+row*.75
				var y=5.15-z*1.52/3+.049*sin(i*15+row)
				var col=palette[(i+row*2)%3]
				Trim.strap(m,Vector3((i-3.5)*.82,y,s*z),Vector3(.818,.21,1.02),col,pitch-s*.081)
				if row==3:
					m.oval(Vector3((i-3.5)*.82,3.53,s*3.05),Vector3(.407,.16,.266),col,6,3)
		var x=2.74*s
		# Close the end of the loft above a shooting window.
		m.tri(Vector3(x,3.36,-2.6),Vector3(x,3.36,2.6),Vector3(x,4.99,0),palette[0])
		m.beam(Vector3(x,3.37,0),Vector3(x,4.97,0),.12,.1,BEAM,6)
	m.beam(Vector3(-3.45,5.08,0),Vector3(3.45,5.08,0),.2,.2,BEAM,8)
	var stem=Vector3(1.91,5.06,0)
	m.beam(stem,stem+Vector3(.22,.97,0),.27,.13,BEAM,7)
	m.oval(stem+Vector3(-.53,.91,0),Vector3(.94,.22,.41),"7eaf27",8,4,-.32)
	m.oval(stem+Vector3(.67,.78,0),Vector3(.61,.16,.32),"bfe438",8,4,.39)

# Crossed fletchings identify the alarmed weapon rooms from either entrance.
static func arrow(m,tail,tip,fin):
	var axis=(tip-tail).normalized()
	m.beam(tail,tip,.025,.025,"fff0ac",5)
	m.beam(tip-axis*.075,tip+axis*.1,.086,.001,GOLD,5)
	for k in [-1,1]:
		var plume=fin*k*.086
		m.quad(tail,tail+axis*.15,tail+axis*.09+plume,tail-axis*.06+plume,"fff3c5")

static func pantry(m,shelf):
	for row in 3:
		var at=shelf+Vector3(.21,.81+row*.59,0)
		Trim.strap(m,at,Vector3(.78,.12,1.34),BEAM)
		for i in 3:
			var jar=at+Vector3(.25,.23,(i-1)*.4)
			m.oval(jar,Vector3(.19,.21,.17),[GOLD,"f3443e","a8d930"][(i+row)%3],7,4)
			m.beam(jar+Vector3.UP*.14,jar+Vector3.UP*.22,.13,.1,BEAM,5)

static func bow_rack(m,shelf):
	var mount=shelf+Vector3(.39,1.35,0)
	for side in [-1,1]:
		Trim.strap(m,mount+Vector3(0,side*.47,0),Vector3(.12,.1,1.21),BEAM)
		var grip=mount+Vector3(.14,0,-.48)
		var elbow=grip+Vector3(0,side*.55,.13)
		var tip=grip+Vector3(0,side*.87,.41)
		m.beam(grip,elbow,.073,.044,"ef7432",6)
		m.beam(elbow,tip,.048,.022,"faaf36",6)
		m.beam(tip,grip+Vector3.BACK*.41,.014,.014,"ffe2b2",4)
	m.beam(mount+Vector3(.14,-.17,-.48),mount+Vector3(.14,.17,-.48),.082,.082,BEAM,6)
	for i in 3:
		var tail=mount+Vector3(.105,-.69,.11+.18*i)
		arrow(m,tail,tail+Vector3.UP*(1.3+.08*i),Vector3.BACK)

static func lodge(w,p,kind):
	var palette=CAPS[kind]
	var m=Carve.new()
	runner(m,p,palette[1])
	for s in [-1,1]:
		var front=Vector3(0,0,s*2.46)
		for k in [-1,1]:
			var end=front+Vector3(k*2.1,1.21,0)
			timber(w,m,p,end,Vector3(1.4,4.54,.34),"e59145")
			for j in 4:
				Trim.strap(m,end+Vector3(0,.66*j-.84,s*.181),Vector3(1.39,.051,.045),"ad5024")
			var jamb=front+Vector3(k*1.46,0,s*.1)
			m.beam(jamb-Vector3.UP,jamb+Vector3.UP*3.35,.16,.14,BEAM,6)
			m.beam(jamb+Vector3.UP*2.34,jamb+Vector3(-k*.65,3.05,0),.11,.12,BEAM,6)
			m.beam(jamb+Vector3.UP*2.15,jamb+Vector3.UP*2.28,.166,.166,GOLD,6)
			var corner=front+Vector3(k*2.7,0,0)
			m.beam(corner-Vector3.UP,corner+Vector3.UP*3.72,.25,.21,BEAM,7)
		timber(w,m,p,front+Vector3.UP*3.17,Vector3(2.83,.62,.37),BEAM)
		var crest=front+Vector3(0,3.13,s*.23)
		if kind==1:
			for k in [-1,1]:
				var axis=Vector3(k*.39,.18,0)
				arrow(m,crest-axis,crest+axis,axis.cross(Vector3.BACK).normalized())
		else:
			Trim.medal(m,crest,.34,s)
		var side=Vector3(s*2.71,0,0)
		var sill=Oakwood.height(p.x+side.x,p.z)-p.y+.85
		timber(w,m,p,side+Vector3.UP*(sill-1)*.5,Vector3(.35,sill+1,4.87),"bb662b")
		timber(w,m,p,side+Vector3.UP*(2.43+sill*.5),Vector3(.35,2.5-sill,4.87),"e79a4b")
		for k in [-1,1]:
			timber(w,m,p,side+Vector3(0,sill+.59,k*1.75),Vector3(.35,1.18,1.37),"dd8844")
			Trim.strap(m,side+Vector3(s*.18,sill+.57,k*1.55),Vector3(.14,1.31,.74),palette[1])
		Trim.strap(m,side+Vector3.UP*sill,Vector3(.72,.14,2.38),BEAM)
		Trim.strap(m,side+Vector3.UP*(sill+1.18),Vector3(.57,.21,2.44),BEAM)
	# Wall-mounted supplies stay clear of the crate and the central route.
	var shelf=Vector3(-2.21,0,-1.59)
	timber(w,m,p,shelf+Vector3.UP*.61,Vector3(.73,3.22,1.19),"8e4524")
	if kind==1: bow_rack(m,shelf)
	else: pantry(m,shelf)
	timber(w,m,p,Vector3.UP*3.49,Vector3(5.81,.28,5.2),"9e5426")
	Trim.lantern(m,Vector3(-1.63,2.98,1.56),.21)
	cap(w,m,p,palette)
	m.attach(w,p,73)
	w.obstacles.append([Oakwood.flat(p),3.49])

static func house(w,p,colour,angle):
	var m=Carve.new()
	var roof=Vector3.UP*2.65
	m.beam(Vector3.DOWN*1.4,roof,1.75,1.61,"ffbe60",16)
	for i in 16:
		var d=Vector3.BACK.rotated(Vector3.UP,i*PI/8)
		m.beam(d*1.74-Vector3.UP,d*1.62+roof,.085,.079,"ad5933",6)
		m.oval(roof+d*1.85,Vector3(.48,.38,.48),colour,8,4)
	m.beam(roof,roof+Vector3.UP*1.3,2.23,.45,colour,16)
	m.beam(roof+Vector3.UP*1.2,roof+Vector3(.28,1.96,0),.23,.16,BEAM)
	m.oval(roof+Vector3(.57,1.7,0),Vector3(.6,.17,.23),"a4d933",8,4,-.33)
	for side in [-1,1]:
		var win=Vector3(side*1.26,1.37,1.15)
		m.oval(win,Vector3(.49,.53,.49),BEAM)
		m.oval(win+Vector3.BACK*.095,Vector3(.45,.46,.48),"fff79d")
		m.beam(win+Vector3(0,-.5,.54),win+Vector3(0,.5,.54),.049,.049,BEAM)
		m.beam(win+Vector3(-.45,0,.54),win+Vector3(.45,0,.54),.048,.048,BEAM)
	m.oval(Vector3(0,.72,1.66),Vector3(.79,1.26,.26),BEAM)
	m.oval(Vector3(0,.72,1.72),Vector3(.66,1.14,.258),"167987")
	m.oval(Vector3(.41,.78,1.95),Vector3.ONE*.093,GOLD)
	m.attach(w,p,62).rotation.y=angle
	w.solid(p+Vector3.UP*.55,Vector2(1.74,3.9))
	w.solid(p+Vector3.UP*2.64,Vector2(2.13,.45))
	w.solid(p+Vector3.UP*3.18,Vector2(1.34,.73))
	w.obstacles.append([Oakwood.flat(p),1.8])

static func build(w):
	for i in Oakwood.DENS.size():
		var name_=Oakwood.DENS.keys()[i]
		var den=Oakwood.DENS[name_]
		var square=den+Vector2(0,20)
		house(w,Oakwood.at(square+Vector2(-5,-2)),["eb4942","177d98"][i],.79)
		for j in LODGES.size():
			lodge(w,Oakwood.at(den+LODGES[j]),j)
		var m=Carve.new()
		var center=Oakwood.at(square)
		m.beam(center+Vector3(3,-1,-1),center+Vector3(3,4,-1),.09,.07,BEAM)
		for j in range(-5,3):
			var a=center+Vector3(j,3.4+j*j*.037,-1)
			var b=center+Vector3(j+1,3.4+(j+1)*(j+1)*.037,-1)
			m.beam(a,b,.03,.03,BEAM,5)
			m.tri(a,b,(a+b)*.5-Vector3.UP*.68,[GOLD,"ef4562","5fedbc"][posmod(j,3)])
		w.signpost(Oakwood.at(square+Vector2(2,3))+Vector3.UP,name_.to_upper())
		w.cache(Oakwood.at(square+Vector2(1,0)),{"Bandage":1,"Scrap":2,"Seeds":12},name_)
		var base=Oakwood.at(den)
		# The earth over the hideout is solid. Approach from the south ramp.
		w.solid(base+Vector3.UP*4.94,Vector3(12,2.92,12))
		m.block(base+Vector3.UP*4.94,Vector3(12,2.92,12),"a55f31")
		for j in 12:
			var bank=base+Vector3(j-5.5,6.35,0)
			m.block(bank,Vector3(1.08,.38,12.25),"96c834" if j%2 else "87b633")
			m.oval(bank+Vector3.BACK*5.96,Vector3(.69,.7+.35*sin(j),.54),"62993b",8,5)
		for z in [-4,0,4,5.9]:
			var top=base+Vector3(0,3.36,z)
			m.block(top,Vector3(8,.26,.3),BEAM)
			for side in [-1,1]:
				var post=top+Vector3.RIGHT*3.2*side
				m.beam(post-Vector3.UP*3.6,post,.21,.2,"773829")
				w.solid(post-Vector3.UP*1.65,Vector2(.2,3.5))
				m.beam(post-Vector3.UP,post-Vector3.RIGHT*side,.13,.13,"a65832")
				m.oval(post+Vector3(-side*.29,-.95,0),Vector3(.19,.38,.18),"ffcb4b")
		for j in 5:
			m.block(base+Vector3(0,.03,j*1.25),Vector3(2.8,.08,1.12),"ad6837")
		var sign=base+Vector3(0,4,6.11)
		w.signpost(sign+Vector3.UP*.94,"!   LOCKBOX   !")
		w.glow(base+Vector3.UP*2,"ffb544",7)
		w.glow(base+Vector3(0,2,5),"ff8a45",6)
		m.attach(w,Vector3.ZERO,77).material_override=w.weather
		w.cache(base+Vector3(0,.1,-1.5),{["Tactical plan","Precision plan"][i]:1,"Battery":1,"Scrap":3,"Acorns":32},"Alarm lockbox")
