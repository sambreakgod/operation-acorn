extends RefCounted

# Round seed houses, a line of pennants and a timbered cellar below the hill.
const GOLD="ffc639"
const BEAM="703538"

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
		var colours=["eb4942","177d98","f89925"]
		for j in 3:
			var pos=square+[Vector2(-5,-2),Vector2(5,-2),Vector2(-4,4)][j]
			house(w,Oakwood.at(pos),colours[(j+i)%3],[.79,-.68,2.4][j])
		var m=Carve.new()
		var center=Oakwood.at(square)
		for j in range(-5,5):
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
