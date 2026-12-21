extends RefCounted
const Fittings=preload("res://scripts/art/landmarks.gd")
const WOOD="78402a"
const RIM="ffa837"

# Each course overhangs the one below it. A lowered midpoint gives each
# shingle its scalloped lip without baking separate blocks around the dome.
static func roof(m,p,blue=false):
	var tones=["258aa4","43bbbd","0e6e94"] if blue else ["ed5327","ff7c27","cf3a1d"]
	var radii=[2.48,2.07,1.52,.88,.27]
	m.beam(p-Vector3.UP*.18,p,2.25,2.46,WOOD,20)
	for j in 4:
		var n=16-j*2
		var center=p+Vector3.UP*(.5*j)
		for i in n:
			var color=Color(tones[(i+2*j)%3])
			var a=Vector3.RIGHT.rotated(Vector3.UP,(i+.5*j)*TAU/n)
			var b=a.rotated(Vector3.UP,PI/n)
			var c=b.rotated(Vector3.UP,PI/n)
			var lip=center+b*radii[j]-Vector3.UP*.13
			var high=center+Vector3.UP*.56
			var tip=high+b*(radii[j+1]-.14)
			for d in [a,c]:
				var corner=center+d*(radii[j]-.04)
				var upper=high+d*(radii[j+1]-.12)
				if d==a: m.quad(lip,corner,upper,tip,color)
				else: m.quad(lip,tip,upper,corner,color)
				m.quad(lip,lip-b*.18,corner-d*.18,corner,color.darkened(.32))
	m.beam(p+Vector3.UP*1.89,p+Vector3(.39,2.74,0),.32,.17,WOOD)
	m.oval(p+Vector3(-.54,2.56,0),Vector3(.94,.24,.42),"81bb29",9,4,-.34)
	m.oval(p+Vector3(.76,2.51,.13),Vector3(.58,.19,.31),"badf29",8,4,.32)

static func window(m,p,d,r):
	var side=d.cross(Vector3.UP)
	m.beam(p-d*.21,p+d*.08,r*1.23,r*1.18,WOOD,14)
	m.beam(p+d*.07,p+d*.165,r*1.02,r,RIM,14)
	m.beam(p+d*.163,p+d*.178,r*.83,r*.83,"57ded7",14)
	var front=p+d*.19
	for axis in [side,Vector3.UP]:
		m.beam(front-axis*r*.92,front+axis*r*.92,.045,.045,WOOD,6)

static func door(m,p):
	# The doorway faces +Z, the same side as the home camera.
	m.beam(p+Vector3(0,1.23,-.23),p+Vector3(0,1.23,.03),.89,.89,WOOD,16)
	m.block(p+Vector3(0,.61,-.081),Vector3(1.78,1.24,.23),WOOD)
	for i in range(-3,4):
		var h=1.23+sqrt(.54-.041*i*i)
		m.block(p+Vector3(i*.2,h*.5,.064),Vector3(.197,h,.12),"199a97" if i%2 else "117f86")
	for h in [.22,1.28]:
		m.block(p+Vector3(0,h,.143),Vector3(1.41,.104,.069),RIM)
	Fittings.medal(m,p+Vector3(0,.83,.13),.244)
	for s in [-1,1]:
		var lamp=p+Vector3(s*1.145,1.47,-.07)
		m.beam(lamp+Vector3.UP*.5,lamp+Vector3(0,.5,-.64),.085,.082,WOOD)
		Fittings.lantern(m,lamp,.248)

static func lodge(m,p,blue):
	m.beam(p,p+Vector3.UP*2.56,1.94,1.82,"e49947",16)
	for j in 5:
		var row=p+Vector3.UP*(.22+j*.456)
		m.beam(row,row+Vector3.UP*.041,1.95-.022*j,1.95-.022*j,"b66330",16)
	for j in 8:
		var d=Vector3.BACK.rotated(Vector3.UP,j*PI/4)
		if j%2==0 and j!=0:
			window(m,p+d*1.895+Vector3.UP*1.39,d,.56)
		if j%2:
			m.beam(p+d*1.91,p+d*1.83+Vector3.UP*2.54,.123,.133,WOOD)
		if j!=0:
			var post=p+d*2.39
			m.beam(post,post+Vector3.UP*.8,.094,.083,WOOD)
			if j!=7:
				m.beam(post+Vector3.UP*.74,p+d.rotated(Vector3.UP,PI/4)*2.39+Vector3.UP*.74,.065,.065,RIM)
	door(m,p+Vector3.BACK*1.969)
	roof(m,p+Vector3.UP*2.58,blue)

static func trader(m,p,color):
	for side in [-1,1]:
		var post=p+Vector3(1.18*side,0,-.34)
		m.beam(post,post+Vector3.UP*2.88,.098,.082,WOOD)
		m.beam(post+Vector3.UP*2.19,post+Vector3(0,2.5,1.15),.067,.056,WOOD)
		var lamp=p+Vector3(1.18*side,1.95,.5)
		m.beam(lamp+Vector3.UP*.32,lamp+Vector3.UP*.493,.032,.034,WOOD,5)
		Fittings.lantern(m,lamp,.17)
	for j in 9:
		var x=(j-4)*.297
		var stripe=color if j%2==0 else "fff2c1"
		var prev=p+Vector3(x,2.85,-1)
		for k in 4:
			var edge=p+Vector3(x,2.85-.025*(k+1)*(k+1),-.55+.45*k)
			var offset=Vector3.RIGHT*.15
			m.quad(prev-offset,prev+offset,edge+offset,edge-offset,stripe)
			prev=edge
		m.oval(prev+Vector3.DOWN*.086,Vector3(.152,.191,.061),stripe,8,4)
	m.block(p+Vector3(0,.49,.58),Vector3(2.45,.98,.64),WOOD)
	m.block(p+Vector3(0,1,.58),Vector3(2.56,.12,.72),RIM)
	m.block(p+Vector3(0,.56,.924),Vector3(.71,.91,.044),"0c8486")
	Fittings.medal(m,p+Vector3(0,.57,.951),.273)
	for s in [-1,1]:
		var tray=p+Vector3(.812*s,1.058,.584)
		m.beam(tray,tray+Vector3.UP*.212,.255,.345,"a4522b",10)
		for h in [.079,.176]:
			m.beam(tray+Vector3.UP*h,tray+Vector3.UP*(h+.041),.286+h*.38,.292+h*.38,RIM,10)
		for i in 5:
			var fruit=tray+Vector3.RIGHT.rotated(Vector3.UP,i*PI*.5)*(.171 if i<4 else 0.0)+Vector3.UP*(.26 if i<4 else .386)
			m.oval(fruit,Vector3(.115,.119,.115),"ee3932" if s==1 else "f7a124",7,4)
			if s==1:
				m.oval(fruit+Vector3(.043,.11,0),Vector3(.074,.04,.049),"a2d535",6,3,-.38)
			else:
				m.oval(fruit+Vector3.UP*.07,Vector3(.128,.063,.128),WOOD,7,3)

static func forge(m,p):
	# Back wall leaves the upgrade trophies, counter and interaction lane clear.
	for s in [-1,1]:
		var base=p+Vector3(s*1.21,0,-.7)
		m.beam(base,base+Vector3.UP*2.49,.12,.1,WOOD)
		for j in 4:
			m.block(p+Vector3(s*(.171+.332*j),3.06-j*.184,-.44),Vector3(.44,.159,1.92),"256d99" if j%2 else "3b98a3",Vector3(0,0,-s*.506))
	m.block(p+Vector3(.717,2.948,-.91),Vector3(.496,1.09,.582),"675562")
	m.block(p+Vector3(.717,3.47,-.91),Vector3(.636,.14,.69),"ad9390")
	m.block(p+Vector3(0,1.603,-.92),Vector3(1.74,1.914,.49),"655065")
	m.oval(p+Vector3(0,1.696,-.672),Vector3(.635,.694,.097),"382533",12,6)
	for j in 7:
		var angle=j*PI/6
		var center=p+Vector3(.72*cos(angle),1.68+.72*sin(angle),-.653)
		m.block(center,Vector3(.293,.374,.271),"a89083" if j%2 else "947c79",Vector3(0,0,angle))
	for j in range(-2,3):
		var flame=p+Vector3(.183*j,1.493,-.563)
		m.oval(flame,Vector3(.162,.517-abs(j)*.103,.089),"fa5623",7,4,j*.154)
		m.oval(flame+Vector3(0,-.052,.067),Vector3(.133,.363-abs(j)*.084,.057),"ffcf36",7,4,j*.159)

static func vault(m,p):
	# Fixed arch sits just outside the moving panel's full-width clearance.
	var center=p+Vector3(0,2.04,.33)
	for i in 13:
		var a=PI*i/13
		var b=a+PI/13
		var inner=center+Vector3(cos(a),sin(a),0)*1.456
		var outer=center+Vector3(cos(b),sin(b),0)*1.456
		m.beam(inner,outer,.251,.251,WOOD if i%2 else "9e5028",8)
		if i%2: m.oval(inner+Vector3.BACK*.233,Vector3(.068,.066,.057),RIM,6,4)
	for s in [-1,1]:
		var foot=p+Vector3(s*1.454,0,.343)
		m.beam(foot,foot+Vector3.UP*2.04,.243,.251,WOOD)
		for h in [.16,1.81]:
			m.beam(foot+Vector3.UP*h,foot+Vector3.UP*(h+.153),.259,.26,RIM)
		var lamp=p+Vector3(s*2.293,1.871,.668)
		m.beam(lamp+Vector3.UP*.59,lamp+Vector3(0,.59,-.531),.093,.092,WOOD)
		Fittings.lantern(m,lamp,.302)
	var cell=center+Vector3(0,1.413,.168)
	m.block(cell,Vector3(1.109,.544,.398),"213849")
	m.block(cell+Vector3.BACK*.162,Vector3(.951,.428,.127),RIM)
	for j in range(-1,2):
		m.block(cell+Vector3(.28*j,0,.231),Vector3(.226,.297,.043),"afff60")

# Lookout beyond the dispatch perch, clear of the playable deck and owl.
static func lookout(m,p):
	for x in [-1,1]:
		for z in [-1,1]:
			var foot=p+Vector3(x*.88,-6,z*.81)
			var post=p+Vector3(x*.78,4.72,z*.77)
			m.beam(foot,post,.164,.129,WOOD)
			m.beam(post-Vector3.UP*.37,post+Vector3.UP*.96,.094,.083,"a2572b")
			if x==1: m.beam(post+Vector3.UP*.86,post+Vector3(-x*1.56,.86,0),.073,.078,RIM)
			if z==1: m.beam(post+Vector3.UP*.86,post+Vector3(0,.86,-z*1.54),.073,.078,RIM)
			m.beam(post-Vector3.UP*.48,post+Vector3(-x*1.56,-2.61,0),.097,.085,WOOD)
	m.block(p+Vector3.UP*4.67,Vector3(2.08,.22,2.05),"bd692e")
	var mast=p+Vector3(-.78,5,-.77)
	m.beam(mast,mast+Vector3.UP*2.31,.094,.063,WOOD)
	m.oval(mast+Vector3.UP*2.31,Vector3.ONE*.113,RIM,7,4)
	var top=mast+Vector3.UP*2.17
	var low=top+Vector3.DOWN*.826
	var fork=top+Vector3(-1.32,-.34,.1)
	m.quad(top,low,low+Vector3(-1.04,.093,.18),top+Vector3(-1.04,.126,.18),"f5331d")
	m.tri(low+Vector3(-1.04,.093,.18),fork,low+Vector3(-1.913,-.054,-.11),"ec281b")
	m.tri(top+Vector3(-1.04,.126,.18),top+Vector3(-1.897,.147,-.11),fork,"ec281b")
	m.tri(top+Vector3(-1.04,.126,.18),fork,low+Vector3(-1.04,.093,.18),"ff4f2c")
	var scope=p+Vector3(.02,5.91,.36)
	m.beam(p+Vector3.UP*4.64,scope,.12,.077,WOOD)
	var axis=Vector3(.69,.23,.74).normalized()
	m.beam(scope-axis*.48,scope+axis*.73,.122,.224,"26475b")
	m.beam(scope+axis*.64,scope+axis*.785,.271,.27,RIM)
	m.beam(scope+axis*.781,scope+axis*.794,.218,.218,"69f9ed")
	m.beam(scope-axis*.52,scope-axis*.38,.167,.149,RIM)
