extends RefCounted
const F=preload("res://scripts/art/fauna.gd")
const SOFT="fff1ca"
const INK=F.INK
static var models={}

# Small, non-combat residents. The face looks down local -Z.
static func build(kind):
	if models.has(kind): return models[kind]
	var m=Carve.new()
	var tint={"Robin":"97503b","Rabbit":"fff2d7","Hedgehog":"ac5732","Frog":"83d72a"}[kind]
	var bunny=kind=="Rabbit"
	var hog=kind=="Hedgehog"
	var frog=kind=="Frog"
	var bird=kind=="Robin"
	var h=.4 if hog or frog else .59
	m.oval(Vector3(0,h*.72,.16),Vector3(.43,h*.71,.54),tint,12,8)
	m.oval(Vector3(0,h*.69,-.083),Vector3(.36,h*.63,.4),"fff08c" if frog else SOFT,12,7)
	var head=Vector3(0,h+.19,-.27)
	m.oval(head,Vector3(.48 if frog else .412,.32 if frog else .403,.396),"ffcc88" if hog else tint,14,8)
	if bird:
		m.oval(head+Vector3(0,-.125,-.088),Vector3(.381,.356,.347),"ff5931",12,8)
		for j in [-1,0,1]:
			var tuft=head+Vector3(.08*j,.3,0)
			F.sweep(m,[tuft,tuft+Vector3(0,.129,.048),tuft+Vector3(.069*j,.21-.07*abs(j),.192)],
				[.067,.068,0],tint)
			F.feather(m,Vector3(0,.51,.44),Vector3(.15*j,.92-.081*abs(j),1.083),.109,"502f42")
	if frog:
		m.oval(head+Vector3(0,-.135,-.102),Vector3(.427,.185,.318),"fbed88",12,7)
	for s in [-1,1]:
		var eye=head+Vector3(.222*s,.255 if frog else .043,-.34 if bird else -.31)
		if frog:
			m.oval(eye,Vector3(.188,.199,.161),tint)
			eye.z-=.093
		F.eye(m,eye,.127 if frog else .111,s,"86462b" if not frog else "fbac22",false,true)
		m.oval(head+Vector3(s*.292,-.071,-.285),Vector3(.081,.047,.045),"ff9870",8,4)
		if bunny:
			var ear=head+Vector3(.21*s,.481,.041)
			m.oval(ear,Vector3(.156,.455,.116),tint,12,8,s*.24)
			m.oval(ear+Vector3(0,.045,-.063),Vector3(.102,.336,.067),"ff9398",10,8,s*.24)
			m.oval(ear+Vector3(-.013*s,.014,-.095),Vector3(.067,.275,.04),"ffc1af",8,6,s*.24)
		if hog:
			var ear=head+Vector3(.301*s,.235,-.057)
			m.oval(ear,Vector3(.137,.149,.095),"733835")
			m.oval(ear+Vector3(0,.01,-.051),Vector3(.101,.109,.064),"ff9a85")
		if bird:
			m.oval(Vector3(.35*s,h,.23),Vector3(.133,.25,.44),"503043")
			for j in 4:
				var root=Vector3(.4*s,.686-j*.062,.042)
				F.sweep(m,[root,root+Vector3(.059*s,.023,.199),root+Vector3(.033*s,.039,.625-.058*j)],
					[.072,.078,.012],"ac613b" if j%2 else "753c2b")
			m.beam(Vector3(.143*s,.217,.069),Vector3(.174*s,.058,-.018),.039,.031,"ee7426")
		else:
			m.oval(Vector3(.3*s,h*.41,.25),Vector3(.204,.198,.32),tint,10,6)
			m.oval(Vector3(.253*s,h*.42,-.23),Vector3(.118,.185,.14),tint if frog else SOFT,8,5,s*.21)
		if frog:
			for j in [-1,0,1]:
				var toe=Vector3(.265*s+.083*j,.044,-.442+.053*abs(j))
				m.beam(Vector3(.255*s,.09,-.302),toe,.03,.025,tint,5)
				m.oval(toe,Vector3(.048,.039,.053),"ffbb39",7,4)
				m.oval(Vector3(.416*s,.315,.191+.099*j),Vector3.ONE*.052,"bfff49",6,4)
			m.oval(head+Vector3(.079*s,.003,-.391),Vector3(.018,.022,.016),INK,6,4)
		else:
			var paw=Vector3(.175*s,.071,.019)
			m.oval(paw,Vector3(.136,.081,.231),"ff9324" if bird else SOFT,9,5)
			for j in [-1,0,1]:
				m.oval(paw+Vector3(.069*j,.005,-.142),Vector3(.045,.052,.107),"ffb332" if bird else "fffaf1",7,4)
	if bunny or hog:
		m.oval(head+Vector3(0,-.174,-.438),Vector3(.087,.072,.055),INK,8,5)
		m.oval(head+Vector3(0,-.209,-.467),Vector3(.052,.029,.024),"ff7583",7,4)
		for s in [-1,1]:
			m.oval(head+Vector3(.071*s,-.111,-.39),Vector3(.119,.093,.116),SOFT)
			if bunny: m.block(head+Vector3(.026*s,-.176,-.489),Vector3(.049,.074,.023),"ffffff")
		m.oval(head+Vector3(0,-.079,-.501),Vector3(.091,.065,.063) if hog else Vector3(.068,.051,.049),INK if hog else "e56c74")
		m.oval(head+Vector3(-.019,-.053,-.547),Vector3.ONE*.018,"fffdf0",6,4)
	if hog:
		for row in 6:
			for j in 8:
				var a=Vector3.UP.rotated(Vector3.FORWARD,(j-3.5)*.381+.091*(row%2))
				var p=Vector3(0,.385,-.205+row*.141)+a*.265
				var tip=p+a*(.451-.046*row)+Vector3.BACK*.249
				var joint=p.lerp(tip,.73)
				m.beam(p,joint,.142,.058,["5f3342","773b30","984a2e"][(row+j)%3],6)
				m.beam(joint,tip,.058,0,"ffbb65" if (row+j)%3==1 else "b26238",6)
	if bunny: m.oval(Vector3(0,.54,.694),Vector3.ONE*.22,"fffdf4")
	if frog:
		var points=[]
		var radii=[]
		for j in range(-5,6):
			points.append(head+Vector3(j*.058,-.123+.00285*j*j,-.418+.00294*j*j))
			radii.append(.018 if abs(j)<5 else .009)
		F.sweep(m,points,radii,INK,5)
	if bird:
		m.beam(head+Vector3(0,-.089,-.384),head+Vector3(0,-.111,-.581),.093,.009,"b74a25")
		m.beam(head+Vector3(0,-.038,-.391),head+Vector3(0,-.072,-.613),.106,.007,"ffbf22")
	models[kind]=m.bake()
	return models[kind]
