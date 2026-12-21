extends RefCounted
# Shared fittings for both modes. All parts are added to their owner's surface.
const OAK="693322"
const BRASS="ffb33a"
const LIGHT="ffe28c"
const WEBBING="366443"

static func medal(m,p,size,side=1):
	var front=Vector3.BACK*side*size
	m.beam(p,p+front*.24,size,size*.96,OAK,12)
	m.beam(p+front*.23,p+front*.44,size*.89,size*.82,BRASS,12)
	var nut=p+front*.45
	m.oval(nut,Vector3(.42,.56,.12)*size,"a94c19",8,4)
	m.oval(nut+Vector3.UP*size*.24,Vector3(.54,.27,.19)*size,LIGHT,8,4)
	m.beam(nut+Vector3.UP*size*.32,nut+Vector3(.22,.68,0)*size,size*.11,size*.07,OAK,5)

static func lantern(m,p,r,green=false):
	var glass="98ff3f" if green else "ffc131"
	var core="e5ff9c" if green else "fff69d"
	var axis=Vector3.UP*r
	m.beam(p-axis*1.23,p+axis*1.23,r*.71,r*.86,glass,8)
	m.oval(p,Vector3(.94,1.17,.94)*r,core,8,5)
	for s in [-1,1]:
		var rim=p+axis*1.12*s
		m.beam(rim,rim+axis*.37*s,r*1.15,r*.85,OAK,8)
		m.beam(rim,rim+axis*.17*s,r*1.17,r*1.17,BRASS,8)
	for i in 4:
		var bar=p+Vector3.RIGHT.rotated(Vector3.UP,.785+i*PI*.5)*r
		m.beam(bar-axis*1.14,bar+axis*1.14,r*.085,r*.09,OAK,5)
	m.beam(p+axis*1.44,p+axis*1.97,r*.78,r*.23,BRASS,8)

# A simple six-face box for the thin webbing and metalwork. Using beveled
# blocks for these details on every loot box costs more than the chest itself.
static func strap(m,p,size,color,angle=0.0):
	var half=size*.5
	var basis=Basis(Vector3.RIGHT,angle)
	var axes=[basis.x*half.x,basis.y*half.y,basis.z*half.z]
	for i in 3:
		var u=axes[(i+1)%3]
		for side in [-1,1]:
			var v=axes[(i+2)%3]*side
			var center=p+axes[i]*side
			m.quad(center-u-v,center-u+v,center+u+v,center+u-v,color)

static func crate_base(m,p):
	# Hollow box with an actual interior when the lid swings up.
	m.block(p+Vector3.UP*.069,Vector3(1.16,.13,.85),OAK)
	for s in [-1,1]:
		m.block(p+Vector3(s*.538,.312,0),Vector3(.082,.49,.78),"ac5822")
		for j in 3:
			m.block(p+Vector3(0,.187+j*.147,s*.392),Vector3(1.16,.148,.072),["b96927","d48030","c06724"][j])
		for x in [-1,1]:
			strap(m,p+Vector3(.534*x,.103,.391*s),Vector3(.123,.186,.099),BRASS)
			var belt=p+Vector3(.365*x,.29,.434*s)
			strap(m,belt,Vector3(.127,.54,.037),WEBBING)
			var buckle=belt+Vector3(0,.091,.03*s)
			strap(m,buckle,Vector3(.154,.138,.035),BRASS)
			strap(m,buckle+Vector3.BACK*.019*s,Vector3(.088,.074,.014),OAK)
	for s in [-1,1]:
		var hinge=p+Vector3(s*.365,.545,-.43)
		m.beam(hinge-Vector3.RIGHT*.087,hinge+Vector3.RIGHT*.087,.041,.041,BRASS,6)
	medal(m,p+Vector3(0,.365,.425),.147)

static func crate_lid(m,p):
	# Curved slats and two continuous bands share the hinge at y=.56, z=-.43.
	m.block(p+Vector3.UP*.587,Vector3(1.18,.075,.872),OAK)
	for i in 5:
		var a=(i-2)*.195
		var center=p+Vector3(0,.727-.024*(i-2)*(i-2),.169*(i-2))
		m.block(center,Vector3(1.183,.097,.184),["bd6223","de8432","e7953b","da7d2a","be5f20"][i],Vector3(a,0,0))
		for s in [-1,1]:
			var band=center+Vector3(s*.365,.053,0)
			strap(m,band,Vector3(.127,.027,.19),WEBBING,a)
	for s in [-1,1]:
		m.oval(p+Vector3(.554*s,.61,0),Vector3(.042,.141,.413),"c47124",10,4)
		for x in [-1,1]:
			strap(m,p+Vector3(x*.53,.604,s*.396),Vector3(.136,.111,.109),BRASS)
			m.beam(p+Vector3(x*.53,.604,s*.446),p+Vector3(x*.53,.604,s*.465),.029,.025,OAK,6)
	# Cream slingshot mark on the lid.
	var fork=p+Vector3(0,.788,-.035)
	m.beam(fork,p+Vector3(0,.765,.182),.04,.036,"fff5b4",6)
	for s in [-1,1]:
		m.beam(fork,p+Vector3(.119*s,.765,-.173),.04,.031,"fff5b4",6)

static func landing(m):
	# The inner stump is flush with the ground. The outer markers still follow
	# the 3.96m gameplay radius on sloping terrain.
	m.beam(Vector3.DOWN*.5,Vector3.UP*.062,1.61,1.55,OAK,24)
	m.beam(Vector3.UP*.061,Vector3.UP*.073,1.44,1.42,"e7a554",24)
	for j in 4:
		var radius=.38+.31*j
		for i in 24:
			var a=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/24)
			var b=a.rotated(Vector3.UP,TAU/24)
			var y=Vector3.UP*.077
			m.quad(y+a*radius,y+a*(radius+.033),y+b*(radius+.033),y+b*radius,"b96a2a")
	for i in 8:
		var a=i*TAU/8
		var d=Vector3.RIGHT.rotated(Vector3.UP,a)
		m.block(d*1.48,Vector3(.32,.24,.26),BRASS,Vector3(0,a,0))
		m.beam(d*1.48,d*1.48+Vector3.UP*.147,.07,.055,OAK,6)
	m.beam(Vector3.ZERO,Vector3.UP*3.92,.17,.114,OAK,10)
	for h in [.16,.38,1.48,2.41,3.58,3.84]:
		m.beam(Vector3.UP*h,Vector3.UP*(h+.12),.2,.194,BRASS,10)
	m.beam(Vector3.UP*2.92,Vector3(.69,3.57,0),.078,.069,OAK)
	m.beam(Vector3(-.19,3.59,0),Vector3(1.32,3.59,0),.12,.097,"a95727")
	m.beam(Vector3(1.04,3.58,0),Vector3(1.04,3.21,0),.04,.041,BRASS,6)
	lantern(m,Vector3(1.04,2.74,0),.254,true)
	m.oval(Vector3.UP*4.02,Vector3(.143,.173,.143),"b8ff56",8,4)
	# Wind-curved green pennant with a cream flight feather on both faces.
	var edges=[]
	for i in 9:
		var p=Vector3(-.08-i*.204,3.5-.09*sin(i*.72),.045*sin(i*.91))
		edges.append([p,p+Vector3.DOWN*(1.03-.017*i)])
		if i:
			var prev=edges[i-1]
			var curr=edges[i]
			m.quad(prev[0],prev[1],curr[1],curr[0],"23b665" if i!=8 else "a6ed42")
	for s in [-1,1]:
		var root=Vector3(-.48,2.58,.054*s)
		var tip=Vector3(-1.21,3.33,.054*s)
		m.beam(root,tip,.038,.014,"fffac1",5)
		for j in 4:
			var q=root.lerp(tip,.23+j*.154)
			m.tri(q,q+Vector3(-.31,.088,0),q+Vector3(-.157,.173,0),"fffac1")
			m.tri(q,q+Vector3(-.042,.306,0),q+Vector3(-.135,.137,0),"fffac1")
