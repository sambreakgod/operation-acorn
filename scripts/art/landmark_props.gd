extends RefCounted
const Fittings=preload("res://scripts/art/landmarks.gd")
const WOOD="6b3022"

# One mesh per biome for every bounce pad. Leave the gameplay origin and
# landing radius exactly where the match simulation expects them.
static var caps={}
static func spring(w,p,tint):
	if not caps.has(tint):
		var m=Carve.new()
		m.oval(Vector3.UP*.065,Vector3(.754,.169,.673),"729d20",10,4)
		m.beam(Vector3(-.056,0,0),Vector3(.05,.44,0),.367,.218,"f6cc85",10)
		m.beam(Vector3(.05,.43,0),Vector3.UP*.73,.218,.49,"fff1b8",10)
		m.oval(Vector3.UP*.736,Vector3(1.281,.214,1.281),"ffdf95",18,6)
		for i in 22:
			var d=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/22)
			m.beam(Vector3.UP*.56+d*.38,Vector3.UP*.66+d*1.23,.058,.039,"ffefbb",5)
		m.oval(Vector3.UP*.839,Vector3(1.34,.442,1.34),tint,18,8)
		m.oval(Vector3.UP*1.274,Vector3(.244,.041,.244),"fff8e3",9,4)
		for i in 12:
			var d=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)
			var r=.66 if i%2 else 1.103
			var h=.839+.442*sqrt(1-r*r/(1.34*1.34))
			var spot=Vector3.UP*h+d*r
			var normal=(Vector3.UP+d*.254*r/(h-.839)*.442).normalized()
			var size=.158 if i%2 else .092
			m.beam(spot-normal*.04,spot+normal*.018,size,size*.93,"fff7d5",8)
		for i in 3:
			var foot=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*.696
			m.beam(foot,foot+Vector3.UP*.266,.096,.064,"fff3b1",6)
			m.oval(foot+Vector3.UP*.273,Vector3(.206,.123,.206),tint,8,4)
		caps[tint]=m.bake()
	var node=MeshInstance3D.new()
	node.mesh=caps[tint]
	node.position=p
	node.visibility_range_end=58
	w.add_child(node)

static func hive(m,p,r):
	for j in 6:
		var width=(.392+.589*sin((j+.18)*PI/5.4))*r
		m.oval(p+Vector3.UP*(j-2.5)*.332*r,Vector3(width,.281*r,width),"ffa125" if j%2 else "ffbe26",12,4)
	var mouth=p+Vector3(0,.078,.96)*r
	m.beam(mouth-Vector3.BACK*.102*r,mouth+Vector3.BACK*.085*r,.336*r,.285*r,"e97712",10)
	m.beam(mouth+Vector3.BACK*.08*r,mouth+Vector3.BACK*.101*r,.22*r,.221*r,"472029",10)
	for j in 5:
		var d=Vector3.RIGHT.rotated(Vector3.UP,(j+.2)*TAU/5)
		m.oval(p+(d*.537+Vector3.DOWN*.717)*r,Vector3(.096,.218+j*.055,.092)*r,"ffdf33",7,4)
	m.beam(p+Vector3.UP*r,p+Vector3.UP*r*1.41,r*.121,r*.086,WOOD,7)

# Keep the support after the suspended target drops, on one shared surface.
static func support(m,anchor,foot):
	var branch=anchor+Vector3.UP*1.13
	var elbow=branch+Vector3(-1.78,.82,-.126)
	var base=foot+Vector3(-2.3,-.64,-.31)
	m.beam(base,elbow,.204,.224,WOOD)
	m.beam(elbow,elbow+Vector3(-.262,.482,.05),.232,.128,WOOD)
	m.oval(elbow+Vector3(-.226,.693,0),Vector3(.973,.55,.82),"779924",8,4)
	m.beam(branch+Vector3(-1.78,.82,-.126),branch,.245,.131,WOOD)
	m.beam(branch,branch+Vector3(.82,.174,.087),.135,.057,WOOD)
	for j in 5:
		m.oval(branch+Vector3(.586+.105*j,.34-.038*j,.076*j),Vector3(.258,.094,.167),"5ea520" if j%2 else "b1d522",6,4,.73-j*.17)

static func hazard(m,honey):
	var center=Vector3.UP*.45
	var branch=Vector3(0,1.58,0)
	if honey:
		hive(m,center,.681)
		m.beam(center+Vector3.UP*.916,branch,.058,.052,WOOD,6)
	else:
		m.oval(center-Vector3.UP*.11,Vector3(.591,.66,.591),"d67721",12,7)
		m.oval(center+Vector3.UP*.296,Vector3(.71,.349,.71),WOOD,12,6)
		for i in 14:
			var d=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/14)
			m.oval(center+Vector3.UP*.224+d*.621,Vector3(.121,.12,.118),"91481e",6,4)
		m.beam(center+Vector3.UP*.536,branch,.127,.074,WOOD)

static func load_cart(m):
	for s in [-1,1]:
		m.block(Vector3(s,.581,0),Vector3(.119,.536,1.54),"a6521e")
		Fittings.medal(m,Vector3(0,.59,.857*s),.241,s)
		for edge in [-1,1]:
			var rail=Vector3(edge*.961,.59,s*.846)
			m.block(rail,Vector3(.156,.562,.068),"413746")
			for h in [-.185,.185]:
				m.oval(rail+Vector3(0,h,.044*s),Vector3(.046,.046,.037),"ffbd44",6,3)
		# Keep a clear seat in the middle when a player rides the cart.
		for i in 5:
			var base=Vector3(s*(.628+.184*(i%2)),.365,(i-2)*.245)
			var tip=base+Vector3(s*.123,.587+.28*sin(i*2.42),.06*(i-2))
			m.beam(base,tip,.092,.209,"27cde9" if i%2 else "148dda",5,.22)
			m.beam(tip,tip+(tip-base).normalized()*.251,.211,.003,"95fffe",5,.23)

static func picnic(m):
	var colors=["bf2220","ff8981","fffbd6"]
	for x in 12:
		for z in 8:
			var p=Vector3(x*.5-3,.057,z*.5-2)
			m.quad(p,p+Vector3.RIGHT*.5,p+Vector3(.5,0,.5),p+Vector3.BACK*.5,colors[x%2+z%2])
	var center=Vector3(-.984,.119,.12)
	for j in 6:
		var p=center+Vector3.UP*(.092*j)
		m.beam(p,p+Vector3.UP*.093,.472+.029*j,.501+.029*j,"ab5824" if j%2 else "dc8934",12)
	for j in 8:
		var a=center+Vector3.UP*.54+Vector3.RIGHT.rotated(Vector3.BACK,j*PI/8)*.566
		var b=center+Vector3.UP*.54+Vector3.RIGHT.rotated(Vector3.BACK,(j+1)*PI/8)*.566
		m.beam(a,b,.059,.057,"d27c26",7)
	for j in 7:
		var p=center+Vector3.UP*.604+Vector3.RIGHT.rotated(Vector3.UP,j*TAU/7)*.414
		m.oval(p,Vector3(.149,.163,.149),"e63323" if j%2 else "97c625",8,4)
		m.beam(p+Vector3.UP*.127,p+Vector3(.041,.213,0),.031,.021,WOOD,5)
