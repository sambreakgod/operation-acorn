extends RefCounted

# Folded leaves with a raised centre vein. The same motif ties the kit,
# acorns, weapon stocks and sight housings together.
static func leaf(m,base,tip,width,color):
	var mid=base.lerp(tip,.46)
	var ridge=mid+Vector3.UP*width.length()*.52
	for s in [-1,1]:
		var flank=mid+width*s
		m.tri(base,flank,ridge,color if s>0 else Color(color).darkened(.18))
		m.tri(ridge,flank,tip,color)
	m.beam(base,ridge,.009,.006,"cadc52",4)
	m.beam(ridge,tip,.006,.001,"cadc52",4)

static func nut(m,p,r,shell="c46929",cap="643320"):
	m.oval(p,Vector3(.83,1.12,.83)*r,shell,10,6)
	m.beam(p+Vector3.DOWN*r,p+Vector3.DOWN*1.24*r,r*.26,.002,"f6ad43",6)
	m.oval(p+Vector3.UP*.61*r,Vector3(.97,.5,.97)*r,cap,10,5)
	for i in 10:
		var side=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/10)
		m.oval(p+(side*.81+Vector3.UP*.5)*r,Vector3(.19,.23,.19)*r,"9d5528",5,3)
	m.beam(p+Vector3.UP*r,p+Vector3(.27,1.49,0)*r,r*.15,r*.097,cap,6)

static func grenade():
	var m=Carve.new()
	nut(m,Vector3.ZERO,.21,"db6823")
	for i in 8:
		var d=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8)
		m.beam(d*.17,d*.15+Vector3.DOWN*.117,.012,.009,"9b3824",4)
	m.beam(Vector3.DOWN*.04,Vector3.UP*.024,.18,.18,"176862",10)
	m.beam(Vector3.UP*.008,Vector3.UP*.024,.185,.185,"ffca42",10)
	for side in [-1,1]:
		var rivet=Vector3(0,-.011,.183*side)
		m.oval(rivet,Vector3(.045,.046,.019),"ffbf25",7,4)
		m.oval(rivet+Vector3.BACK*.014*side,Vector3(.026,.027,.012),"ef4323",6,3)
	leaf(m,Vector3(.024,.242,0),Vector3(-.254,.328,.025),Vector3(.02,.043,.102),"8ad638")
	for i in 12:
		var p=Vector3(.105,.299,0)
		var d=Vector3.RIGHT.rotated(Vector3.BACK,i*TAU/12)
		m.beam(p+d*.07,p+d.rotated(Vector3.BACK,TAU/12)*.07,.014,.014,"ffda52",5)
	return m

static func bark(m,p,width,height,angle=0.0):
	var basis=Basis(Vector3.BACK,angle)
	for i in 5:
		var at=p+basis*Vector3((i-2)*width*.194,0,.017*abs(i-2))
		var tall=height*(1-.055*abs(i-2))
		m.block(at,Vector3(width*.21,tall,.082),["60301d","99512e","773e23","ab6035","63341e"][i],Vector3(0,0,angle))
		for s in [-1,1]:
			var grain=at+Vector3.FORWARD*.043
			m.beam(grain+basis*Vector3(.013*s,-tall*.41,0),grain+basis*Vector3(.009*s,tall*.29,0),.008,.001,"e49248",4)
	for s in [-1,1]:
		var knot=p+basis*Vector3(s*width*.31,0,-.041)
		m.beam(knot-basis.y*height*.5,knot+basis.y*height*.5,.021,.021,"b3be47",6)
	m.oval(p+Vector3.FORWARD*.049,Vector3(.043,.034,.021),"ffc347",7,4)

static func plate():
	var m=Carve.new()
	bark(m,Vector3.ZERO,.72,.43)
	for side in [-1,1]:
		m.block(Vector3(.222*side,0,.021),Vector3(.063,.429,.111),"92401d")
		for y in [-.117,.117]:
			var p=Vector3(.222*side,y,.015)
			m.beam(p+Vector3.FORWARD*.069,p+Vector3.BACK*.074,.032,.033,"ffb12c")
	var base=Vector3(-.112,-.064,.064)
	leaf(m,base,base+Vector3(.234,.141,.01),Vector3(-.043,.07,.014),"94c532")
	return m

static func wear(actor):
	var rows=[]
	for i in 3:
		var m=Carve.new()
		bark(m,Vector3(0,.59+i*.16,-.47),.62,.19)
		for side in [-1,1]:
			var pos=Vector3(.393*side,.69+i*.15,-.013)
			m.oval(pos,Vector3(.108,.106,.23),["70351e","9a5023","bb6529"][i],9,4)
			m.oval(pos+Vector3(side*.091,0,0),Vector3(.026,.044,.055),"f6b648",6,3)
		var row=m.attach(actor.body)
		row.hide()
		rows.append(row)
	return rows
