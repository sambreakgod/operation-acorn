extends Node3D
const F=preload("res://scripts/art/fauna.gd")
const Hunter=preload("res://scripts/art/hunters.gd")
const INK=F.INK
const GOLD=F.HONEY
const SHELL={"Ant":"cb3122","Stag":"6325aa","Spider":"7631ae","Ladybird":"ff1c2e",
	"Queen":"c3296d","Dragonfly":"0ebebe","Mosquito":"fa9823","Mantis":"86ce28"}
# Share baked surfaces only. Each actor owns its joints and attack state.
static var models={}
var hunter
var shell
var wings=[]
var legs=[]
var clock=0.0
var sting=0.0
var kick=0.0

func build(kind,tint):
	var key=[kind,tint]
	if kind in ["Hornet","Wasp","Mantis","Centipede"]: hunter=Hunter.new()
	if not models.has(key): models[key]=sculpt(kind,SHELL.get(kind,tint))
	for item in models[key]:
		var part=MeshInstance3D.new()
		part.mesh=item[1]
		part.position=item[2]
		add_child(part)
		match item[0]:
			"body": shell=part
			"wing": wings.append(part)
			"leg": legs.append(part)
			"blade": hunter.blades.append(part)
			"plate": hunter.plates.append(part)

func sculpt(kind,tint):
	var parts=[]
	var m=Carve.new()
	var queen=kind=="Queen"
	var flying=kind in ["Mosquito","Dragonfly","Wasp","Hornet"]
	var spider=kind=="Spider"
	var beetle=kind in ["Stag","Ladybird"]
	var jaw="691f31" if kind in ["Ant","Centipede","Hornet"] else INK
	var head=Vector3(0,.433,-.365)
	if queen: head.y=.59
	if kind=="Mantis": head.y=.743
	var face="29223c" if kind=="Ladybird" else tint
	m.oval(Vector3(0,.323,-.074),Vector3(.261,.25,.28),jaw if beetle else tint)
	if beetle:
		carapace(m,kind,tint)
	elif kind=="Dragonfly":
		for i in 7:
			var r=.135-i*.009
			var p=Vector3(0,.36+.009*i*i,.19+i*.163)
			m.oval(p,Vector3(r,r,.17),"09567b" if i%2 else tint,8,5)
			m.oval(p+Vector3.UP*r*.79,Vector3(.061,.034,.097),"74f9e7",6,4)
	elif kind=="Mosquito":
		F.sweep(m,[Vector3(0,.34,0),Vector3(0,.36,.34),Vector3(0,.27,.55),
			Vector3(0,.15,.82),Vector3(0,.13,1.02)],[.08,.09,.185,.15,0],"dc2440",10)
		m.oval(Vector3(0,.329,.71),Vector3(.053,.025,.071),"ffbca0",7,4)
		F.sweep(m,[head,head+Vector3(0,-.091,-.32),head+Vector3(0,-.236,-.798)],[.104,.041,0],INK)
	elif kind=="Mantis":
		m.beam(Vector3(0,.29,.059),head,.18,.119,"87d626")
		F.sweep(m,[Vector3(0,.36,0),Vector3(0,.34,.29),Vector3(0,.45,.54),Vector3(0,.66,.92)],
			[.12,.242,.178,0],"388e3f",9)
	elif kind not in ["Wasp","Hornet","Centipede"]:
		var rump=Vector3(0,.394,.39)
		var size=Vector3(.383,.356,.457) if spider or queen else Vector3(.307,.285,.411)
		m.oval(rump,size,"481d6a" if spider else "831539" if queen else "86252f",12,7)
		m.oval(rump+Vector3.UP*.063,size*.92,tint,12,6)
		for s in [-1,1]:
			m.oval(rump+size*Vector3(.43*s,.91,-.02),Vector3(.058,.026,.132),
				"df84fa" if spider else "ff9b6c",8,4,-.49*s)
	if queen: regalia(m,head)
	m.oval(head,Vector3(.342,.199,.243) if kind=="Mantis" else Vector3(.311,.265,.256),face,12,8)
	if kind!="Mosquito":
		m.oval(head+Vector3(0,-.121,-.207),Vector3(.126,.084,.042),INK,10,5)
		m.oval(head+Vector3(0,-.155,-.243),Vector3(.074,.028,.012),"ff6983",8,4)
	for s in [-1,1]:
		var eye=head+Vector3(.149*s,.027,-.19)
		if kind=="Mantis": eye+=Vector3(.083*s,.026,.044)
		var radius=.145 if flying or kind=="Mantis" else .121
		if kind=="Ladybird":
			m.oval(eye+Vector3(.034*s,-.034,.03),Vector3(.153,.165,.091),F.MILK)
		F.eye(m,eye,radius,s,"e2b1ff" if spider else "98fcff" if kind=="Dragonfly" else "ffb72d",false,true)
		F.brow(m,eye,radius,s,jaw)
		if spider:
			for i in 2:
				var dot=head+Vector3(s*(.065+.125*i),.191-.034*i,-.149+.048*i)
				m.oval(dot,Vector3.ONE*.062,INK,8,4)
				m.oval(dot+Vector3(-.009,.023,-.046),Vector3.ONE*.018,"e9adff",5,3)
		elif kind not in ["Stag","Queen"]:
			var bulb=head+Vector3(.347*s,.47 if not flying else .365,.048)
			F.sweep(m,[head+Vector3(.122*s,.161,0),head+Vector3(.175*s,.35,-.034),
				head+Vector3(.249*s,bulb.y-head.y,-.019),bulb],[.037,.025,.019,.013],jaw,5)
			m.oval(bulb,Vector3(.038,.04,.056),jaw,7,4)
		var hinge=head+Vector3(.17*s,-.11,-.17)
		if kind=="Stag": antler(m,hinge,s)
		elif kind in ["Ant","Spider","Centipede","Queen","Hornet"]:
			F.sweep(m,[hinge,hinge+Vector3(.047*s,-.046,-.088),hinge+Vector3(.014*s,-.13,-.172),
				hinge+Vector3(-.094*s,-.167,-.199)],[.065,.079,.045,0],F.MILK if spider or queen else jaw)
		if flying or queen:
			parts.append(["wing",wing(s,kind),Vector3(s*.09,.52,.018)])
		for j in (4 if spider else 2 if kind=="Mantis" else 3):
			var leg=Carve.new()
			var reach=.59 if spider else .43
			var z=(j-1.5 if spider else j-1)*.197
			var knee=Vector3(reach*.75*s,.28 if spider else .14,z*.57)
			var foot=Vector3(reach*s,-.27,z*1.32)
			if flying: knee.y=-.1; foot.z+=.22
			var leg_tint="2f924a" if kind=="Mantis" else jaw
			var r=.084 if spider or kind=="Hornet" else .057
			F.sweep(leg,[Vector3.ZERO,knee*.59,knee,knee.lerp(foot,.58),foot],
				[r*.7,r,r*.86,r*.58,0],leg_tint,6)
			leg.oval(knee,Vector3.ONE*r*1.13,"ad53dd" if spider else tint,7,4)
			if spider or queen:
				leg.beam(knee.lerp(foot,.32),knee.lerp(foot,.46),r*.82,r*.75,"c565e8" if spider else GOLD,6)
			parts.append(["leg",leg.bake(),Vector3(.118*s,.27,z)])
	if hunter: hunter.build(parts,m,kind,tint)
	parts.append(["body",m.bake(),Vector3.ZERO])
	return parts

func carapace(m,kind,tint):
	var lady=kind=="Ladybird"
	var center=Vector3(0,.352,.294)
	var size=Vector3(.466,.441,.537)
	m.oval(center,size,INK,16,10)
	for s in [-1,1]:
		var shell_center=center+Vector3(.144*s,.054,0)
		var scale=Vector3(.339,.421,.54)
		m.oval(shell_center,scale,tint,14,9)
		for point in [Vector3(.31,.94,.1),Vector3(.82,.47,.32),Vector3(.71,.53,-.45),Vector3(.14,.58,.8)]:
			var p=shell_center+point*scale*Vector3(s,1,1)*(.891 if lady else .94)
			m.oval(p,Vector3.ONE*(.086 if lady else .049),INK if lady else "47d5eb",8,5)
		m.oval(shell_center+Vector3(.054*s,.371,-.189),Vector3(.059,.023,.087),"ffefb3" if lady else "a7faff",8,4)
	F.sweep(m,[center+Vector3(0,.229,-.41),center+Vector3(0,.441,-.193),
		center+Vector3(0,.454,.133),center+Vector3(0,.315,.416)],[.015,.023,.021,.013],INK,5)

func antler(m,p,s):
	var fork=p+Vector3(.249*s,.045,-.29)
	var horn=p+Vector3(.248*s,.212,-.493)
	F.sweep(m,[p,p+Vector3(.146*s,.023,-.091),fork,horn,p+Vector3(.081*s,.341,-.561)],
		[.084,.113,.101,.071,0],"342050",9)
	for joint in [fork,horn]:
		m.beam(joint,joint+Vector3(-.18*s,.039,-.041),.068,.002,"ffbc35",6)

func regalia(m,p):
	for i in 9:
		var d=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/9)
		m.oval(p+Vector3.DOWN*.239+d*.238,Vector3.ONE*.097,F.MILK,7,4)
		var root=p+Vector3.UP*.191+d*.189
		var tip=root+d*.091+Vector3.UP*(.14+.107*maxf(0,-d.z))
		m.beam(root,tip,.086,.012,GOLD,6)
		m.oval(tip,Vector3.ONE*.031,"ffdf51",6,4)
	m.oval(p+Vector3.UP*.242,Vector3(.248,.079,.248),GOLD)
	m.oval(p+Vector3(0,.286,-.238),Vector3(.081,.107,.05),"f5145f",6,4)
	m.oval(p+Vector3(-.023,.32,-.276),Vector3.ONE*.022,"ffffff",6,3)

func wing(s,kind):
	var w=Carve.new()
	var queen=kind=="Queen"
	var vein="f88bab" if queen else "65bdc6"
	for i in 2:
		var end=Vector3((1.15-.32*i)*s,.077,.042+.682*i)
		if queen: end.y+=.67-.29*i
		F.feather(w,Vector3.ZERO,end,.176,"ffe3ee" if queen else "c3fcff")
		w.beam(Vector3.ZERO,end*.91+Vector3.UP*.068,.022,.007,vein,5)
		for j in 3:
			var a=end*(.14+.17*j)+Vector3.UP*.096
			w.beam(a,a+end*.15+Vector3(0,-.017,.126),.011,.004,vein,4)
	return w.bake()

func pose(dt,speed,mode):
	clock+=dt
	if hunter: hunter.pose(clock,mode)
	sting=max(0,sting-dt*5)
	for i in wings.size(): wings[i].rotation.z=sin(clock*38)*.75*(1 if i==0 else -1)
	for i in legs.size(): legs[i].rotation.y=sin(clock*17+i*PI)*min(.38,speed*.14)
	shell.rotation.x=sting*.51+(.46 if mode=="warn" else .066*sin(clock*8))
	shell.position.y=.037*sin(clock*10)
