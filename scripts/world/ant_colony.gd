extends RefCounted

# The old gap between Root Hall and Heartstone contains two brood islands.
# Enter from either end, choose a flank, then cross the open treasury.
const NAME="Amber Vault"
const CENTER=Vector3(0,-20,-19)
const GOLD="ffd351"
const SHELL="ae4d31"
const SHADE="55283c"
const LIGHT="ffe398"
const WINGS=["69fce8","ff9834"]

static func contains(p:Vector3):
	var q=(p-CENTER).abs()
	if q.y>6 or (q.x<6 and q.z>8 and q.z<15): return false
	return (q.x<=12 and q.z<=21) or (q.x<=3 and q.z<=29)

static func build(w):
	var shell=Carve.new()
	var art=Carve.new()
	# Keep broad surfaces square at the seams. A bevel on a 42m floor
	# would otherwise leave dark, apparently bottomless corners.
	deck(w,shell,0,24,42)
	for s in [-1,1]:
		deck(w,shell,s*25,6,8)
		wall(w,shell,Vector2(12.3*s,0),Vector2(.6,42.6))
		wall(w,shell,Vector2(3.3*s,25),Vector2(.6,8))
		for side in [-1,1]:
			wall(w,shell,Vector2(8.1*side,21.3*s),Vector2(9,.6))
		# Both islands run from floor to ceiling. They also stop shots
		# through the centre of the chamber from reaching the other end.
		wall(w,shell,Vector2(0,s*11.5),Vector2(12,7))
		brood(art,s)
		entry(w,art,s)
		lane(art,s,WINGS[0 if s<0 else 1])
	treasury(art)
	for z in [-18,0,18]:
		var lamp=w.glow(CENTER+Vector3(0,3.6,z),"ffb243" if z==0 else "ffa564",9)
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=18
		lamp.distance_fade_length=5
	shell.attach(w,CENTER,68)
	art.attach(w,CENTER,54).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func deck(w,m,z,width,length):
	var top=Vector3(0,0,z)
	var x=Vector3.RIGHT*width*.5
	var d=Vector3.BACK*length*.5
	w.solid(CENTER+top+Vector3.DOWN*.3,Vector3(width,.6,length),false,"stone")
	w.solid(CENTER+top+Vector3.UP*6.4,Vector3(width,.8,length),false,"stone")
	m.quad(top-x-d,top+x-d,top+x+d,top-x+d,"654252")
	var roof=top+Vector3.UP*6
	m.quad(roof-x-d,roof-x+d,roof+x+d,roof+x-d,"412439")

static func wall(w,m,at,span):
	w.solid(CENTER+Vector3(at.x,3,at.y),Vector3(span.x,6,span.y),false,"stone")
	# A cutaway through compacted clay, with warm and cool strata.
	var corners=[Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
	var rings=[]
	for y in [0,.62,2.9,4.7,6]:
		var ring=[]
		for n in corners:
			var q=at+n*span*.5
			var warp=.16*sin(q.x*1.4+q.y+2*y) if y>0 and y<6 else 0.0
			ring.append(Vector3(q.x,y+warp,q.y))
		rings.append(ring)
	for k in 4:
		for j in 4:
			var next=(j+1)%4
			m.quad(rings[k][j],rings[k][next],rings[k+1][next],rings[k+1][j],["512d41","804039","974936","623040"][k])

static func entry(w,m,s):
	var dz=Vector3.BACK*s
	# The overhead arch can be read from the existing lift rooms. Its
	# reverse tells players which room and return route they are taking.
	# Bridge the bevel at each existing chamber's floor and step up
	# from the new 6m ceiling to the chambers' 6.5m ceilings.
	m.block(dz*29+Vector3.DOWN*.08,Vector3(6.4,.19,1.3),"98654b")
	m.block(dz*29+Vector3.UP*6.36,Vector3(6.4,.87,.76),SHADE)
	var arch=dz*26.5
	for side in [-1,1]:
		var foot=arch+Vector3.RIGHT*side*2.88
		var knee=foot+Vector3.UP*3.45
		m.beam(foot,knee,.28,.2,SHADE,6)
		m.beam(knee,arch+Vector3.UP*5.4,.24,.32,SHELL,6)
		m.oval(knee,Vector3(.27,.44,.27),GOLD,6,4)
		m.beam(foot+dz*2,foot-dz*5,.085,.085,LIGHT,5)
		for j in 2:
			var rail=Vector3.RIGHT*side*.88
			var join=dz*(29-j*4)+rail+Vector3.UP*.035
			m.beam(join,join-dz*4,.054,.054,"c39985",5)
	for j in 8:
		var tie=dz*(28.55-j)
		m.beam(tie-Vector3.RIGHT*1.17,tie+Vector3.RIGHT*1.17,.045,.045,"94634b",5)
	var sign=arch+Vector3.UP*4.56
	m.block(sign,Vector3(4.22,.94,.32),SHADE)
	m.block(sign+Vector3.UP*.47,Vector3(4.15,.08,.38),GOLD)
	for face in [-1,1]:
		var label=Label3D.new()
		label.text=NAME.to_upper() if face==1 else ("ROOT HALL" if s<0 else "HEARTSTONE")
		label.modulate=Color(GOLD if face==1 else "77ffd1")
		label.font_size=52
		label.outline_size=7
		label.rotation.y=PI if face*s<0 else 0.0
		label.position=CENTER+sign+dz*face*.19
		label.visibility_range_end=22
		w.add_child(label)

static func brood(m,s):
	var dz=Vector3.BACK*s
	# An amber-eyed queen's head overlooks each fork. Mandibles frame
	# the two coloured routes, and the crown repeats above the treasure.
	var face=dz*15+Vector3.UP*3.2
	m.oval(face,Vector3(2,1.6,.7),"cd5532",10,6)
	for side in [-1,1]:
		var cheek=face+Vector3.RIGHT*side
		var eye=cheek+dz*.56+Vector3.UP*.17
		m.oval(eye,Vector3(.53,.71,.31),SHADE,8,5,side*.25)
		m.oval(eye+dz*.2,Vector3(.38,.54,.19),GOLD,7,4,side*.25)
		m.oval(eye+dz*.36+Vector3(-.10,.24,0),Vector3.ONE*.103,"fffbd4",6,3)
		var jaw=cheek-Vector3.UP*.86+dz*.46
		var tip=jaw+Vector3(side*.17,-.67,.09*s)
		m.beam(jaw,tip,.27,.19,LIGHT,6)
		m.beam(tip,tip+Vector3(-side*.79,-.36,.04*s),.19,.016,LIGHT,6)
		var joint=cheek+Vector3(side*.92,2.05,.38*s)
		m.beam(cheek+Vector3.UP,joint,.1,.083,SHADE,6)
		m.beam(joint,joint+Vector3.RIGHT*side*1.17,.083,.14,SHADE,6)
		m.oval(joint+Vector3.RIGHT*side*1.18,Vector3(.23,.16,.18),GOLD,6,4)
		# Egg chambers in the back of the brood wall, above eye level.
		for row in 2:
			for col in 3:
				var p=Vector3(side*(.92+col*1.78+row*.43),1.86+row*1.88,-s*8.03)
				m.beam(p,p-dz*.15,.96,.89,SHELL,6)
				m.beam(p-dz*.13,p-dz*.22,.75,.69,SHADE,6)
				if (row+col)%3!=0:
					m.oval(p-dz*.24,Vector3(.39,.58,.29),"fff0b7" if row else GOLD,7,4,side*.17)
	# Crown points double as stalactite silhouettes against the clay.
	for j in [-1,0,1]:
		var base=face+Vector3(j*.48,1.16,.36*s)
		m.beam(base,base+Vector3(j*.33,1.2-abs(j)*.29,0),.38,.04,GOLD,5)

static func lane(m,side,color):
	var dx=Vector3.RIGHT*side
	# Rippling raised clay ribs frame the route without blocking the
	# six-metre lanes. Stick to the outer edges for shoulder camera room.
	for z in [-18,-11,-5,0,5,11,18]:
		var base=dx*12+Vector3.BACK*z
		var joint=base+Vector3.UP*4.4
		m.beam(base,joint,.42,.33,SHADE,6)
		m.beam(joint,joint+Vector3.UP*1.68-dx*3.1,.33,.49,SHADE,6)
		m.oval(base+Vector3.UP*2.46,Vector3(.5,.75,.64),SHELL,6,4)
		m.oval(base+Vector3.UP*2.46-dx*.38,Vector3(.21,.54,.34),color,6,4)
	for s in [-1,1]:
		var dz=Vector3.BACK*s
		var a=dx*1.8+dz*18+Vector3.UP*.02
		var b=dx*9+dz*18+Vector3.UP*.02
		var c=dx*9+Vector3.UP*.02
		m.beam(a,b,.065,.065,color,5)
		m.beam(b,c,.065,.065,color,5)
		# Broad arrows at each choice of direction.
		for j in 3:
			var mark=b-dz*(2.6+5*j)
			for k in [-1,1]:
				m.beam(mark+dx*k*.54+dz*.43,mark,.084,.084,color,5)
		var tip=dx*6.5+Vector3.UP*.02
		m.beam(tip+dx*.65+dz*.7,tip,.1,.1,GOLD,5)
		# Amber rivulets and hanging roots on the flank of each island.
		for j in 4:
			var root=dx*6+dz*(9+j*1.62)+Vector3.UP*6
			var end=root-Vector3.UP*(1.48+(j%3)*.65)+dx*.17
			m.beam(root,end,.41,.13,"b55028",6)
			m.oval(end,Vector3(.16,.29,.16),GOLD,6,4)

static func treasury(m):
	# Leave the middle clear for the loot box and its interaction radius.
	# The hanging amber jewel has a matching, flush floor inlay.
	for i in 12:
		var a=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)
		var b=a.rotated(Vector3.UP,TAU/12)
		m.beam(a*3,b*3,.072,.072,GOLD,5)
		m.beam(a*3.34,b*3.34,.044,.044,"f49b38",5)
		var k=a*2.68+Vector3.UP*.024
		m.tri(k+a.cross(Vector3.UP)*.21,k-a.cross(Vector3.UP)*.21,k-a*.58,LIGHT)
		if i%2: continue
		var pin=a*1.48+Vector3.UP*4.74
		m.beam(pin,pin+a*.73+Vector3.UP*1.32,.11,.19,SHADE,6)
		m.beam(pin,pin-a*.77-Vector3.UP*.75,.16,.02,GOLD,5)
	m.beam(Vector3.UP*4.65,Vector3.UP*5.12,1.6,1.82,SHELL,12)
	m.beam(Vector3.UP*4.61,Vector3.UP*4.77,1.65,1.65,GOLD,12)
	m.beam(Vector3.UP*3.49,Vector3.UP*4.34,.02,.88,"ff9225",7)
	m.beam(Vector3.UP*4.34,Vector3.UP*4.61,.88,.64,"fff177",7)
