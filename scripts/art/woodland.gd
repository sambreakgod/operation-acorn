class_name Woodland
extends RefCounted

const BARK=["3c1f2b","6b3020","9a5234","ce7732"]
const MOSS=["188344","81bc25","c8e738","087355"]
const LEAF=["fa5c12","ff9621","ffc627","0c8468","71ac18"]
const BRASS="f8b448"
const PINE="11667d"

# Vertex alpha is reserved for the woodland material. Keep the same crown
# ramp across the two tree meshes, even on the cheaper phone detail level.
static func crown(index):
	var tint=Color(LEAF[index%LEAF.size()])
	tint.a=.25
	return tint

static func distant_oak(index):
	var m=Carve.new()
	m.beam(Vector3.DOWN,Vector3.UP*18,1.16,.67,BARK[index+1],8,.34)
	for i in 6:
		var d=Vector3.RIGHT.rotated(Vector3.UP,i*PI/3)
		var p=Vector3.UP*(10+i*1.6)+d*4
		m.beam(Vector3.UP*(8+i*1.6),p,.47,.19,BARK[1],5)
		var tint=crown(index+i)
		m.oval(p+Vector3.UP,Vector3(4.6,2.4,4.6),tint,7,3)
		var edge=p+d.normalized()*3.1
		m.oval(edge,Vector3(2.64,1.61,2.27),tint.darkened(.16),5,2)
		# Break up the straight underside of the distant crown.
		for j in 4:
			var axis=d.rotated(Vector3.UP,j*1.15-1.725)
			var across=axis.cross(Vector3.UP)*.49
			var leaf=edge+axis*1.42-Vector3.UP*.62
			var peak=leaf+axis*1.53-Vector3.UP*(.94+.51*sin(j*4+i))
			var mid=leaf.lerp(peak,.48)
			m.tri(leaf,mid+across,peak,tint)
			m.tri(leaf,peak,mid-across,tint.lightened(.22))
	return m.bake()

static func oak(index,forks=null):
	var m=Carve.new()
	var rings=[]
	var count=18
	for row in [[-1.0,1.22],[.44,1.01],[2.7,.98],[7,.97],[12,.83],[18,.51],[24,.09]]:
		var ring=[]
		for i in count:
			var a=i*TAU/count
			var r=row[1]*(1+.053*sin(i*26+index)+.016*sin(5*a+row[0]))
			ring.append(Vector3(r*cos(a)+.021*row[0],row[0],r*sin(a)))
		rings.append(ring)
	m.skin(rings,"884436",.26)
	for i in count:
		var d=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/count)
		var root=d*randf_range(1.55,2.55)
		var heel=randf_range(.28,.57)
		var tint=Color(BARK.pick_random()).lerp(Color("94482b"),.49)
		# Tapered flutes at the base of the trunk flow into curving roots.
		var root_side=d.cross(Vector3.UP)
		var bend=d*(1.1+heel*.35)+root_side*.08+Vector3.UP*heel
		var root_elbow=root*.82+root_side*.18+Vector3.UP*.135
		var spine=d*.86+Vector3.UP*(1.46+heel*3)
		m.beam(spine,bend,.129,.272,tint,6,.18)
		m.beam(bend,root_elbow,.267,.178,tint,6,.21)
		m.beam(root_elbow,root-Vector3.UP*.24,.181,.062,tint,5)
		m.tri(spine+root_side*.18,bend+d*.28,root_elbow+root_side*.14,tint.lightened(.13))
		if i%4==index: bracket(m,d,1.1+.9*heel+i%3)
		if i%3==0:
			# Moss follows the elbow instead of projecting into the path on slopes.
			m.beam(root_elbow+Vector3.UP*.09,root-Vector3.UP*.18,.104,.041,MOSS.pick_random(),5)
		for j in 4:
			var y=j*3.0+randf_range(0,1.2)
			var start=d*(.991-.014*y)+Vector3.UP*y+Vector3.RIGHT*.021*y
			var high=start+Vector3.UP*randf_range(1.1,3.8)+d*.02
			var edge=start.lerp(high,.52)+root_side*(.11*sin(i*2+j))+d*.038
			var bark=Color(BARK.pick_random())
			m.tri(start,edge-root_side*.047,high,bark.darkened(.21))
			m.tri(start,edge+root_side*.047,high,bark.lightened(.09))
		if i%2: continue
		var p=Vector3.UP*randf_range(11.7,18)
		var elbow=p+d*2.1+Vector3.UP*1.6
		var end=elbow+d*randf_range(2.6,4.3)+Vector3.UP*randf_range(.4,3)
		if forks!=null: forks.append([p,elbow,end])
		m.beam(p,elbow,.52,.31,BARK[1])
		m.beam(elbow,end,.331,.12,BARK[2])
		m.beam(elbow,end*.5+elbow*.5+Vector3.UP*2,.22,.02,BARK[1])
		var tone=crown(i+index)
		for j in 3:
			var size=randf_range(1.5,3.1)
			var point=end+Vector3(randf_range(-2,2),randf_range(.2,2.4),randf_range(-2,2))
			m.oval(point,Vector3(size,size*.57,size),tone.darkened(randf()*.28),8,4)
			# Clumps along the silhouette and hanging sprays under each bough.
			var edge=point+d*size*.74-Vector3.UP*size*.27
			m.oval(edge,Vector3(.49,.32,.57)*size,tone.lightened(.08),7,3)
			for k in 5:
				var outward=d.rotated(Vector3.UP,(k-2)*.59)
				var side=outward.cross(Vector3.UP)*size*.125
				var base=edge+outward*size*.33
				var tip=base+(outward*.32-Vector3.UP*(.18+.18*sin(i+j+k)))*size
				var ridge=base.lerp(tip,.45)
				m.tri(base,ridge+side,tip,tone.darkened(.11))
				m.tri(base,tip,ridge-side,tone.lightened(.24))
	m.oval(Vector3(0,22,0),Vector3(6,4,6),crown(index),10,6)
	return m.bake()

static func bracket(m,d,y):
	# Tiny shelves of luminous honey fungus and a spray of climbing ivy.
	for j in 3:
		var face=d.rotated(Vector3.UP,j*.21)
		var p=face*1.02+Vector3.UP*(y+j*.195)+Vector3.RIGHT*.021*y
		var size=.29-.049*j
		m.oval(p,Vector3(size,.052,size),"ffe097",7,3)
		m.oval(p+Vector3.UP*.039,Vector3(size*.96,.067,size*.96),Color("ed6b237f"),7,3)
	for j in 9:
		var angle=.54+.23*sin(j*.79)
		var axis=d.rotated(Vector3.UP,angle)
		var p=axis*1.063+Vector3.UP*(y+.46-j*.141)+Vector3.RIGHT*.021*y
		var side=axis.cross(Vector3.UP)*.12
		var ridge=p+axis*.12-Vector3.UP*.079
		var end=p+side*(1.3 if j%2 else -1.3)-Vector3.UP*.279+axis*.088
		m.quad(p,ridge-side,end,ridge,"347942")
		m.quad(p,ridge+side,end,ridge,"82b939")

static func rock():
	var m=Carve.new()
	for i in 4:
		var p=Vector3(randf()-.5,.1,randf()-.5)
		var r=Vector3(randf_range(.62,1.18),randf_range(.58,1.14),randf_range(.61,.98))
		m.oval(p,r,["58618a","727fa2","8b84a5"].pick_random(),7,4,.18)
		m.oval(p+Vector3.UP*r.y*.35,r*Vector3(.88,.73,.89),MOSS.pick_random(),7,4,.19)
	return m.bake()

static func cluster(kind,caps=null):
	var m=Carve.new()
	for i in (3 if kind==0 else (6 if kind==1 else 14)):
		var p=Vector3(randf()-.5,0,randf()-.5)
		var h=randf_range(.2,.65)
		var tip=p+Vector3.UP*h
		if kind==0:
			if caps!=null: caps.append([tip,h])
			m.beam(p-Vector3.UP*h*.07,tip,h*.167,h*.09,"ffdfac")
			m.oval(tip,Vector3(.55,.36,.55)*h,Color("ef35217f"),9,5)
			m.oval(tip-Vector3.UP*h*.08,Vector3(.525,.16,.525)*h,"ffd4a2",9,3)
			for j in 6:
				# Six triangles per spot instead of a second round mesh on every cap.
				var axis=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/6)
				var across=axis.cross(Vector3.UP)*h*.07
				var along=(axis-Vector3.UP*.42)*h*.07
				var center=tip+(axis*.29+Vector3.UP*.303)*h
				for k in 6:
					var a=TAU*k/6
					var b=TAU*(k+1)/6
					m.tri(center+Vector3.UP*h*.021,center+across*sin(a)+along*cos(a),center+across*sin(b)+along*cos(b),"ffe8cb")
		elif kind==1:
			m.beam(p,tip,.013,.009,"56bd43",4)
			m.oval(tip+Vector3.UP*.033,Vector3(.052,.041,.052),"ffb722",5,3)
			for j in 5:
				m.tri(tip,tip+Vector3(.174,.054,0).rotated(Vector3.UP,j*1.256),tip+Vector3(.159,.043,0).rotated(Vector3.UP,j*1.256+.87),["fff4d4","ff6196","ac77ff"][i%3])
		elif kind==2:
			var d=Vector3.RIGHT.rotated(Vector3.UP,i*1.65)
			var elbow=p+(d+Vector3.UP)*h*.45
			var side=d.cross(Vector3.UP)*.067
			var col=MOSS.pick_random()
			var foot=p-Vector3.UP*.075
			var crease=elbow+Vector3.UP*.064
			var end=tip+d*h*(.51+.38*sin(i))
			m.tri(foot,elbow-side,crease,Color(col).darkened(.18))
			m.tri(foot,crease,elbow+side,col)
			m.tri(elbow-side,crease,end,col)
			m.tri(crease,elbow+side,end,Color(col).lightened(.19))
		else:
			var d=Vector3.RIGHT.rotated(Vector3.UP,i*2.71)
			m.tri(p+Vector3.UP*.041,p+d*.24,p+d.cross(Vector3.UP)*.134,LEAF.pick_random())
	return m.bake()

const Fittings=preload("res://scripts/art/landmarks.gd")

static func crate_base(m,p):
	Fittings.crate_base(m,p)

static func crate_lid(m,p):
	Fittings.crate_lid(m,p)

static func crate(m,p):
	crate_base(m,p)
	crate_lid(m,p)

static func beacon():
	var m=Carve.new()
	for i in 36:
		var d=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/36)
		m.beam(d*3.94-Vector3.UP*.53,d*3.94+Vector3.UP*(.24 if i%3 else .58),.082,.055,"ffc34a",6)
	# Keep the extraction circle visible from above.
	for i in 24:
		var a=TAU*i/24
		var d=Vector3.RIGHT.rotated(Vector3.UP,a)
		var e=d.rotated(Vector3.UP,TAU/28)
		m.quad(d*3.71+Vector3.UP*.09,d*3.9+Vector3.UP*.09,e*3.9+Vector3.UP*.09,e*3.71+Vector3.UP*.09,"75ffd6")
		if i%3==0:
			var side=d.cross(Vector3.UP)*.29
			var p=d*3.94+Vector3.UP*.68
			m.tri(p+side,p-side,p-Vector3.UP*.38,"fff4bb")
	Fittings.landing(m)
	return m

static func cabin(upgraded):
	var m=Carve.new()
	for i in range(-14,15):
		m.block(Vector3(i*.485,-.137,0),Vector3(.48,.27,9),BARK.pick_random())
	for i in range(-7,8):
		var p=Vector3(i*.91,0,-3.27)
		m.beam(p,p+Vector3.UP*1.4,.092,.085,BARK[1])
		m.beam(p+Vector3.UP*1.39,p+Vector3(.91,1.39,0),.1,.1,BARK[3])
		if i%4==0:
			m.beam(p+Vector3.UP*1.4,p+Vector3.UP*3.9,.116,.08,BARK[1])
			m.beam(p+Vector3.UP*3.9,p+Vector3(3.64,3.9,0),.082,.082,BARK[2])
		var h=3.88-.5*sin((i%4)*PI/4)
		m.beam(p+Vector3.UP*h,p+Vector3(.91,3.88-.5*sin(((i+1)%4)*PI/4),0),.025,.025,"292321")
		m.oval(p+Vector3.UP*(h-.102),Vector3(.085,.153,.085),"ffdd79")
	var houses=preload("res://scripts/art/landmark_houses.gd")
	houses.lodge(m,Vector3(-4.52,0,-3.77),false)
	for i in 3: crate(m,Vector3(-1.62-i*1.24,.01,-.4+i*.43))
	if upgraded:
		for i in 8: m.block(Vector3(i*.44-1.5,.012,.36),Vector3(.443,.02,2.5),"a04025" if i%3 else BRASS)
		for i in [-1,1]:
			m.block(Vector3(3*i,2.52,-3),Vector3(1,2,.06),"904126")
			m.block(Vector3(3*i,2.55,-2.94),Vector3(.51,.51,.06),BRASS,Vector3(0,0,.785))
	return m
