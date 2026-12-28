extends RefCounted

# A deck has two stalls north of the travel lanes. Replace only these stalls,
# retaining the windmill on the west side of Windmill and the six return lifts.
const STALLS={0:[-5],1:[5],4:[-5,5],5:[5],7:[-5],8:[5]}
const BARK="633039"
const BRASS="ffc144"
const ROPE="ffe29a"
const CAPS=[
	["a12e47","e24245","ff654c"],
	["135979","168894","2bbdb1"],
	["744d88","aa538e","e26fa1"],
	["ba471e","f47b1b","ffae2d"]
]

# The small planks and braces share the deck mesh. Flat ends are enough
# where they butt into another timber or the roof.
static func timber(m,center,dimensions,tint):
	var x=Vector3.RIGHT*dimensions.x*.5
	var z=Vector3.BACK*dimensions.z*.5
	var h=Vector3.UP*dimensions.y
	var p=center-h*.5
	var corners=[p+x+z,p-x+z,p-x-z,p+x-z]
	for i in 4:
		var a=corners[i]
		var b=corners[(i+1)%4]
		m.quad(a,b,b+h,a+h,tint)
	m.quad(corners[0]+h,corners[1]+h,corners[2]+h,corners[3]+h,tint)
	m.quad(corners[3],corners[2],corners[1],corners[0],tint)

static func wall(w,m,p,q,offset,size,tint):
	timber(m,q+offset,size,tint)
	w.solid(p+q+offset,size)

static func hut(w,m,p,i,x):
	if not STALLS.has(i) or x not in STALLS[i]: return false
	var q=Vector3(x,0,-5)
	var outer=Vector3.RIGHT*signf(x)
	var colors=CAPS[(i+int(x>0))%CAPS.size()]
	# Each house has two doorways 2.4 m across. The front enters from
	# the plaza and the side leads back out onto the north bridge.
	for normal in [Vector3.BACK,-outer]:
		var across=normal.cross(Vector3.UP)
		var face=q+normal*2.12
		var broad=across.abs()
		var thin=normal.abs()
		wall(w,m,p,q,-normal*2.12+Vector3.UP*1.48,broad*4.48+thin*.25+Vector3.UP*2.96,"c8773c")
		for s in [-1,1]:
			wall(w,m,p,q,normal*2.12+across*s*1.72+Vector3.UP*1.48,broad*1.04+thin*.25+Vector3.UP*2.96,"eea556")
			timber(m,face+across*s*1.28+Vector3.UP*1.43,broad*.19+thin*.39+Vector3.UP*2.86,BARK)
			timber(m,face+across*s*1.76+Vector3.UP*.32,broad*.96+thin*.29+Vector3.UP*.64,colors[0])
		wall(w,m,p,q,normal*2.12+Vector3.UP*2.73,broad*2.4+thin*.27+Vector3.UP*.46,BARK)
		# Knife-cut striped shop valance, well above a scout's head.
		for j in 7:
			var a=face+normal*.18+across*(j-3)*.36+Vector3.UP*2.72
			var b=a+normal*.53-Vector3.UP*.15
			var edge=across*.18
			var tint=colors[2] if j%2==0 else "ffefb1"
			m.quad(a-edge,a+edge,b+edge,b-edge,tint)
			m.tri(b-edge,b+edge,b-Vector3.UP*.15,tint)
	for s in [-1,1]:
		for t in [-1,1]:
			var post=q+Vector3(2.12*s,0,2.12*t)
			timber(m,post+Vector3.UP*1.5,Vector3(.34,3,.34),BARK)
			timber(m,post+Vector3.UP*2.38,Vector3(.39,.16,.39),BRASS)
	# Back counter with stacked amber jars. It leaves the inside corner
	# open for the turn, including when there is a cache in the centre.
	var counter=Vector3(0,.41,-1.67)
	wall(w,m,p,q,counter,Vector3(3.9,.82,.6),"863f33")
	timber(m,q+counter+Vector3.UP*.4,Vector3(3.98,.09,.66),"ffb758")
	for j in 4:
		var jar=q+Vector3(j*.53-.82,.87,-1.71)
		var lid=jar+Vector3.UP*(.32+.12*(j%3))
		m.beam(jar,lid,.21,.17,colors[2] if j%2 else "ffd42c",6)
		m.beam(lid,lid+Vector3.UP*.08,.19,.2,BARK,6)
	# Lit round pane on the interior wall opposite the side entrance.
	var pane=q+outer*1.96+Vector3.UP*1.66
	m.beam(pane,pane-outer*.08,.75,.69,BARK,12)
	m.beam(pane-outer*.08,pane-outer*.1,.56,.56,"ffde86",12)
	for axis in [Vector3.UP,Vector3.BACK]:
		timber(m,pane-outer*.13,axis*1.23+Vector3.ONE*.07,BARK)
	var ceiling=Vector3.UP*3
	wall(w,m,p,q,ceiling,Vector3(4.96,.23,4.96),BARK)
	timber(m,q+ceiling+Vector3.UP*.1,Vector3(5.02,.09,5.02),BRASS)
	cap(m,q+ceiling,colors,i==4)
	# Two inset tiers approximate the walkable shingled roof.
	w.solid(p+q+Vector3.UP*3.52,Vector3(3.84,.85,3.84))
	w.solid(p+q+Vector3.UP*4.27,Vector2(1.06,.72))
	return true

static func cap(m,base,colors,market):
	# A square eave rounds off to an acorn cap. Offset the stem toward
	# the rear wall so the existing bunting passes in front of the peak.
	var rings=[]
	for level in 4:
		var ring=[]
		var axis=base+Vector3.UP*(.15+level*.57)+Vector3.FORWARD*level*.17
		for j in 16:
			var d=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/16)
			var rim=d/maxf(absf(d.x),absf(d.z))
			var profile=rim.lerp(d,level/3.0)*(2.54-.73*level)
			ring.append(axis+profile)
		rings.append(ring)
	for level in 3:
		for j in 16:
			var a=rings[level][j]
			var b=rings[level][(j+1)%16]
			var c=rings[level+1][(j+1)%16]
			var d=rings[level+1][j]
			var lip=(a+b)*.5-Vector3.UP*.14
			var hue=colors[(level+j)%3]
			m.tri(a,d,lip,hue)
			m.tri(lip,d,c,hue)
			m.tri(lip,c,b,hue)
			m.tri(a,lip,b,colors[0])
	var top=base+Vector3(0,1.86,-.51)
	m.beam(top-Vector3.UP*.06,top+Vector3.UP*.12,.46,.39,BRASS,9)
	m.beam(top,top+Vector3(.32,.92,-.31),.25,.12,BARK,7)
	if market:
		# Twin high pennants are a landmark from the flanking platforms.
		var tip=top+Vector3(.32,2.9,-.31)
		m.beam(top+Vector3(.32,.8,-.31),tip,.085,.062,BARK,6)
		m.oval(tip,Vector3.ONE*.19,BRASS,6,3)
		var a=tip-Vector3.UP*.23
		var b=a+Vector3(1,-.27,.18)
		m.quad(a,b,b-Vector3.UP,a-Vector3.UP,colors[2])
		m.tri(b,b+Vector3(1.18,-.22,-.32),b-Vector3.UP,BRASS)
	else:
		m.oval(top+Vector3(-.5,.67,-.23),Vector3(.77,.2,.41),"94c234",8,4,.34)
		m.oval(top+Vector3(.74,.65,-.3),Vector3(.58,.15,.3),"b5db39",7,3,-.38)

# The cables dip along the outer edges, leaving swinging vines, the
# destructible centre boards and all walking collisions untouched.
static func suspension(m,along,side,length,weak):
	var steps=ceili(length/4.0)
	var half=length*.5
	var tint="ff623b" if weak else BRASS
	for s in [-1,1]:
		var rail=side*s*3.04
		for sign_end in [-1,1]:
			var foot=rail+along*sign_end*(half-.28)
			timber(m,foot+Vector3.UP*1.98,Vector3(.36,5.92,.36),BARK)
			for y in [1.14,4.46]:
				timber(m,foot+Vector3.UP*y,Vector3(.43,.24,.43),tint)
			m.beam(foot+Vector3.UP*4.92,foot+Vector3.UP*5.31,.32,.03,tint,6)
		var last
		for j in steps+1:
			var u=j/float(steps)
			var ground=rail+along*(2*u-1)*(half-.28)
			var at=ground+Vector3.UP*(1.31+3.29*pow(2*u-1,2))
			if j>0:
				# The spans share endpoints, so bake a continuous open prism
				# rather than capped cylinders at every suspension tie.
				var rim=side*.102
				var inset=Vector3.UP*.098
				m.quad(last+rim,last+inset,at+inset,at+rim,ROPE)
				m.quad(last+inset,last-rim,at-rim,at+inset,ROPE)
				m.quad(last-rim,last-inset,at-inset,at-rim,"bc7238")
				m.quad(last-inset,last+rim,at+rim,at-inset,"bc7238")
			if j>0 and j<steps:
				for axis in [along,side]:
					var edge=axis*.042
					m.quad(ground-edge,ground+edge,at+edge,at-edge,"af6535")
			last=at
