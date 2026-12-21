extends RefCounted
# Pickups are centred for the turntable and face +Z on a cache.
const GOLD="ffb728"
const LEATHER="81391d"
const TOAST="bd5b28"
const OLIVE="828018"
const CLOTH="425318"
const TEAL="17767b"
const IVORY="fff3cc"
const RED="db2720"

static func buckle(m,p,r):
	m.block(p,Vector3(1.3,1.14,.32)*r,GOLD)
	m.block(p+Vector3.BACK*.16*r,Vector3(.82,.69,.13)*r,LEATHER)
	m.beam(p+Vector3(0,.5,.26)*r,p+Vector3(0,.06,.26)*r,r*.081,r*.08,GOLD,5)

static func clasp(m,p,r):
	m.oval(p,Vector3(.72,.97,.45)*r,GOLD,8,5)
	m.oval(p+Vector3.UP*.56*r,Vector3(.9,.58,.57)*r,"a54b12",8,4)
	m.beam(p+Vector3.UP*r,p+Vector3(.14,1.34,0)*r,r*.18,r*.15,GOLD,6)

static func handle(m,p,r,col):
	var prev=p+Vector3.RIGHT*r
	for i in range(1,7):
		var next=p+Vector3.RIGHT.rotated(Vector3.BACK,i*PI/6)*r
		m.beam(prev,next,.025,.026,col,6)
		prev=next

static func pack(m,medic=false,dropped=false):
	m.block(Vector3.ZERO,Vector3(.526,.476,.324),CLOTH)
	m.block(Vector3(0,-.032,.043),Vector3(.492,.384,.349),OLIVE)
	m.block(Vector3(0,.13,.082),Vector3(.517,.233,.309),GOLD)
	m.block(Vector3(0,.142,.095),Vector3(.498,.218,.309),OLIVE)
	handle(m,Vector3(0,.225,-.108),.106,LEATHER)
	for side in [-1,1]:
		var x=side*.16
		m.block(Vector3(x,0,-.173),Vector3(.078,.464,.042),LEATHER)
		if medic and side<0:
			var a=Vector3(-.298,-.171,.038)
			m.beam(a,a+Vector3.UP*.341,.086,.084,IVORY,10)
			m.beam(a+Vector3.UP*.132,a+Vector3.UP*.218,.09,.089,TOAST,10)
			continue
		m.block(Vector3(.284*side,-.04,0),Vector3(.134,.304,.262),OLIVE)
		m.block(Vector3(.288*side,.039,0),Vector3(.138,.059,.276),TOAST)
		if not medic:
			m.block(Vector3(x,-.111,.213),Vector3(.067,.251,.038),TOAST)
			buckle(m,Vector3(x,-.071,.233),.076)
			m.beam(Vector3(x-.035,.264,.067),Vector3(x+.035,.264,.067),.119,.119,LEATHER,10)
			buckle(m,Vector3(x,.262,.188),.076)
	if medic:
		m.block(Vector3(0,.133,.249),Vector3(.236,.205,.053),RED)
		for angle in [0,PI/2]:
			m.block(Vector3(0,.133,.277),Vector3(.166,.057,.024),IVORY,Vector3(0,0,angle))
		m.block(Vector3(0,-.109,.214),Vector3(.089,.25,.039),TOAST)
		buckle(m,Vector3(0,-.093,.243),.101)
	else:
		var color="bd2c23" if dropped else "03b2ac"
		m.beam(Vector3(-.347,.264,.067),Vector3(.347,.264,.067),.111,.111,color,12)
		for side in [-1,1]:
			var a=Vector3(.347*side,.264,.067)
			m.beam(a,a+Vector3.RIGHT*side*.004,.076,.076,"80201c" if dropped else "104b57")
			m.beam(a,a+Vector3.RIGHT*side*.008,.046,.046,color)
		clasp(m,Vector3(0,.038,.257),.083)

static func helmet(m):
	# A domed beetle shell with a leather lining and horn tips.
	var prev=[]
	for i in 7:
		var ring=[]
		var a=PI*.5*i/6
		for j in 16:
			var d=Vector3.RIGHT.rotated(Vector3.DOWN,j*TAU/16)
			ring.append(d*Vector3(.36,0,.318)*cos(a)+Vector3.UP*(.324*sin(a)-.047))
		if i>0: m.skin([prev,ring],"4b259d" if i>1 else "36105b")
		prev=ring
	m.beam(Vector3.DOWN*.047,Vector3.UP*.018,.356,.359,LEATHER,16)
	m.beam(Vector3.DOWN*.046,Vector3.DOWN*.061,.315,.316,"4b241a",14)
	for side in [-1,1]:
		var x=side*.312
		m.oval(Vector3(x,-.093,0),Vector3(.059,.173,.129),TOAST,9,5)
		m.oval(Vector3(x*1.072,-.084,0),Vector3(.047,.157,.105),"401b81",9,5)
		var root=Vector3(.214*side,.167,0)
		var joint=Vector3(.244*side,.329,.03)
		m.beam(root,joint,.076,.046,"321462")
		m.beam(joint,Vector3(.133*side,.413,.042),.047,.009,"6136c7")
		var g=Vector3(.131*side,.051,.278)
		m.beam(g*Vector3(1,1,.73),g+Vector3.BACK*.034,.129,.128,LEATHER,12)
		m.beam(g,g+Vector3.BACK*.063,.121,.116,GOLD,12)
		m.oval(g+Vector3.BACK*.06,Vector3(.092,.092,.04),"1456a1",12,6)
		m.oval(g+Vector3(-.027,.044,.083),Vector3(.039,.023,.014),"9cf4ff",7,4)
	m.block(Vector3(0,.057,.31),Vector3(.064,.057,.047),TOAST)

static func vest(m):
	m.block(Vector3(0,-.03,0),Vector3(.522,.5,.312),"103740")
	for side in [-1,1]:
		m.oval(Vector3(.179*side,.22,0),Vector3(.101,.123,.163),TEAL,8,5)
		m.beam(Vector3(.065*side,-.289,.181),Vector3(.065*side,.189,.166),.016,.017,GOLD)
		m.beam(Vector3(.065*side,.18,.166),Vector3(.205*side,.322,.082),.017,.015,GOLD)
		for row in 3:
			for j in 3:
				var x=.124+.075*j+.017*row
				var p=Vector3(x*side,-.187+.157*row,.166-.032*j+.021*row)
				m.block(p,Vector3(.093,.211,.066),[LEATHER,"aa4c22",TOAST][row],Vector3(-.228,.23*side,-.23*side))
				m.beam(p+Vector3(-.018*side,.078,.028),p+Vector3(.024*side,-.073,.056),.007,.001,"e68f46",4)
	for y in [.133,-.115]:
		m.block(Vector3(0,y,.215),Vector3(.221,.073,.041),LEATHER)
		clasp(m,Vector3(0,y,.241),.061)

static func honey(m):
	m.oval(Vector3(0,-.075,0),Vector3(.319,.267,.319),"ff9012",16,8)
	m.beam(Vector3.DOWN*.31,Vector3.DOWN*.278,.18,.21,GOLD,14)
	m.beam(Vector3.UP*.107,Vector3.UP*.242,.184,.185,TOAST,12)
	m.oval(Vector3(0,.245,0),Vector3(.214,.077,.214),RED,16,4)
	# Fold the alternating gingham hem out over the jar.
	for i in 20:
		var u=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/20)
		var v=u.rotated(Vector3.UP,TAU/20)
		var a=.125+.012*(i%2)
		var b=.137-.012*(i%2)
		m.quad(u*.259+Vector3.UP*a,v*.259+Vector3.UP*b,v*.183+Vector3.UP*.199,u*.183+Vector3.UP*.199,IVORY if i%2 else RED)
		m.quad(u*.183+Vector3.UP*.199,v*.183+Vector3.UP*.199,v*.218+Vector3.UP*.249,u*.218+Vector3.UP*.249,RED if i%2 else IVORY)
	m.beam(Vector3.UP*.181,Vector3.UP*.212,.209,.209,"dda556",16)
	m.oval(Vector3(-.161,.006,.261),Vector3(.044,.077,.031),"fff0a7",8,4,.37)
	var coin=Vector3(.086,0,.308)
	m.beam(coin+Vector3.FORWARD*.04,coin,.108,.107,GOLD,12)
	m.beam(coin,coin+Vector3.BACK*.008,.092,.092,LEATHER,12)
	insect(m,coin+Vector3.BACK*.018,.056,GOLD)

static func insect(m,p,r,col):
	m.oval(p,Vector3(.43,.99,.44)*r,col,7,4)
	for side in [-1,1]:
		m.oval(p+Vector3(.68*side,.24,0)*r,Vector3(.55,.32,.16)*r,IVORY,7,4,-side*.46)

static func battery(m):
	m.beam(Vector3.LEFT*.324,Vector3.RIGHT*.324,.191,.191,"02b9d6",14)
	for s in [-1,1]:
		m.beam(Vector3.RIGHT*s*.204,Vector3.RIGHT*s*.37,.229,.228,LEATHER,12)
		m.beam(Vector3.RIGHT*s*.247,Vector3.RIGHT*s*.323,.241,.241,GOLD,12)
		m.beam(Vector3.RIGHT*s*.37,Vector3.RIGHT*s*.384,.16,.163,TOAST,10)
		var p=Vector3(.196*s,.175,0)
		m.beam(p,p+Vector3.UP*.177,.027,.027,GOLD)
		insect(m,Vector3(0,0,s*.191),.106,"f3ff3e")
		m.beam(Vector3(-.226,.114*s,.156),Vector3(.225,.114*s,.156),.009,.01,"9efffb",5)
	m.beam(Vector3(-.215,.348,0),Vector3(.215,.348,0),.029,.029,GOLD)
	m.beam(Vector3(-.14,.348,0),Vector3(.14,.348,0),.05,.05,RED)
