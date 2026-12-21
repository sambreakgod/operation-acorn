extends RefCounted

# Cache the baked parts independently so changes to a coat, weapon or uniform
# don't duplicate the rest of a scout. Every actor keeps its own pose nodes.
static var meshes={}
static var finish:ShaderMaterial
const BRASS=Color("ffb832a0")
const BUCKLE=Color("ffe58ca0")
const LEATHER="71361e"
const CREAM=Color("ffebc338")
const INK="321928"

# Small round fittings and fingers use the same smooth normals as the head,
# with fewer rings. A flat clasp or belt tab needs only six visible faces.
class Sculpt extends Carve:
	func oval(p,r,col,sides=10,layers=6,tilt=0.0):
		var radius=maxf(r.x,maxf(r.y,r.z))
		if radius<.043:
			sides=mini(sides,6)
			layers=mini(layers,3)
		elif radius<.12:
			sides=mini(sides,9)
			layers=mini(layers,5)
		elif radius<.25:
			sides=mini(sides,12)
			layers=mini(layers,6)
		super.oval(p,r,col,sides,layers,tilt)

	func block(p,size,col,rot=Vector3.ZERO):
		if size.length()>.215 or rot!=Vector3.ZERO:
			super.block(p,size,col,rot)
			return
		var r=size*.5
		var a=Vector3(r.x,0,0)
		var b=Vector3(0,r.y,0)
		var c=Vector3(0,0,r.z)
		for i in 3:
			quad(p-a-b-c,p+a-b-c,p+a+b-c,p-a+b-c,col)
			quad(p-a-b+c,p-a+b+c,p+a+b+c,p+a-b+c,col)
			var swap=a
			a=b
			b=c
			c=swap

static func piece(parent,key,draw,pos=Vector3.ZERO):
	if not meshes.has(key):
		if meshes.size()>=96: meshes.erase(meshes.keys()[0])
		var m=Sculpt.new()
		draw.call(m)
		meshes[key]=m.bake()
	if not finish:
		finish=ShaderMaterial.new()
		finish.shader=preload("res://assets/hero.gdshader")
	var node=MeshInstance3D.new()
	node.mesh=meshes[key]
	node.material_override=finish
	parent.add_child(node)
	node.position=pos
	return node

# A curved, pointed lock. Give the middle of the lock a convex face and
# blend the normals around it, preserving a crisp tip against the sky.
static func lock(m,a,b,c,width,depth,tone):
	var rings=[]
	var axes=[]
	for i in 5:
		var t=i*.25
		var p=a.lerp(b,t).lerp(b.lerp(c,t),t)
		var d=(b-a).lerp(c-b,t).normalized()
		var x=Vector3(d.y,-d.x,0).normalized()
		var z=x.cross(d)
		var ring=[]
		var unit=[]
		for j in 8:
			var angle=TAU*j/8
			var r=x*width*cos(angle)+z*depth*sin(angle)
			var n=x*depth*cos(angle)+z*width*sin(angle)
			ring.append(p+r*[.57,1.,.86,.50,.0][i])
			unit.append((n.normalized()+d*(t-.18)*.55).normalized())
		rings.append(ring)
		axes.append(unit)
	for i in 4:
		for j in 8:
			var k=(j+1)%8
			var at=m.v.size()
			m.quad(rings[i][j],rings[i][k],rings[i+1][k],rings[i+1][j],tone.lightened(.065*i))
			if at==m.v.size(): continue
			m.normals[at]=axes[i][j]
			m.normals[at+1]=axes[i][k]
			m.normals[at+2]=axes[i+1][k]
			if at+6==m.v.size():
				m.normals[at+3]=axes[i][j]
				m.normals[at+4]=axes[i+1][k]
				m.normals[at+5]=axes[i+1][j]

static func head(m,fur):
	m.oval(Vector3.ZERO,Vector3(.464,.419,.413),fur,20,12)
	m.oval(Vector3(0,-.22,-.19),Vector3(.306,.166,.195),CREAM,16,8)
	for s in [-1,1]:
		m.oval(Vector3(s*.256,-.109,-.123),Vector3(.251,.192,.246),fur,14,8)
		m.oval(Vector3(s*.218,-.166,-.217),Vector3(.25,.163,.196),CREAM,14,8,-s*.18)
		for i in 4:
			var base=Vector3(.29*s,-.04-.056*i,-.235)
			lock(m,base,base+Vector3(.146*s,.046-.022*i,-.082),base+Vector3((.298-.02*i)*s,.082-.031*i,.033),.07,.091,fur.lightened(.07) if i==0 else CREAM)
		# Guard hairs sweeping across the rear of the cheek.
		for i in 3:
			var base=Vector3(.31*s,.019-.083*i,.071)
			lock(m,base,base+Vector3(.105*s,-.083,.071),base+Vector3((.195-.018*i)*s,-.028,.065),.071,.116,fur.darkened(.04*i))
	# Open smile set into the cream face. A tapered lower lip frames the tongue.
	m.oval(Vector3(0,-.211,-.405),Vector3(.148,.128,.05),CREAM,14,8)
	m.oval(Vector3(0,-.193,-.426),Vector3(.126,.126,.04),"56181c",14,8)
	m.oval(Vector3(0,-.266,-.451),Vector3(.077,.045,.016),"ef5e59",12)
	for s in [-1,1]:
		m.oval(Vector3(s*.079,-.089,-.411),Vector3(.125,.071,.092),CREAM,14,7,.08*s)
		m.block(Vector3(s*.028,-.166,-.469),Vector3(.053,.077,.035),"fffdf4",Vector3(0,0,-s*.12))
	m.oval(Vector3(0,-.038,-.482),Vector3(.079,.044,.046),Color("993029a0"),12,7)
	m.oval(Vector3(0,-.058,-.484),Vector3(.049,.042,.039),Color("9b302ca0"),10)
	m.oval(Vector3(-.012,-.023,-.526),Vector3(.033,.01,.006),"ffb19d",8,4)
	for s in [-1,1]:
		m.oval(Vector3(s*.042,-.053,-.517),Vector3(.011,.006,.005),INK,6,4,s*.45)

static func ear(m,fur,s):
	var a=Vector3(-s*.03,-.136,0)
	var b=Vector3(s*.016,.13,-.016)
	var c=Vector3(s*.134,.334,.02)
	lock(m,a,b,c,.162,.098,fur.darkened(.12))
	lock(m,a+Vector3.FORWARD*.057,b+Vector3.FORWARD*.074,c*.71+Vector3.FORWARD*.039,.096,.057,Color("fb9677"))
	for i in 3:
		var p=Vector3((.09-.063*i)*s,.025,.003)
		lock(m,p,p+Vector3(.058*s,.186,-.026),p+Vector3((.098-.035*i)*s,.234+.062*i,.028),.053,.056,fur.darkened(.1*i))

static func foot(m,fur,s):
	m.oval(Vector3(0,-.095,.022),Vector3(.155,.212,.162),fur)
	m.beam(Vector3(0,-.135,0),Vector3(.021*s,-.396,0),.127,.078,fur)
	m.oval(Vector3(.027*s,-.37,-.065),Vector3(.121,.091,.202),fur)
	for j in [-1,0,1]:
		m.oval(Vector3(s*(.041+j*.081),-.393,-.191+.033*abs(j)),Vector3(.062,.067,.115),fur.lightened(.086),8,5)

static func arms(m,fur,relaxed):
	for s in [-1,1]:
		var joint=Vector3(.282*s,.938,-.012)
		var elbow=Vector3(.409*s,.746,-.043)
		var palm=Vector3(.473*s,.528,-.098)
		if not relaxed:
			joint-=Vector3(.25,.926,-.35)
			elbow=Vector3(.405*s-.25,-.018,.126 if s==1 else -.137)
			palm=Vector3(.02,-.032,-.1 if s==1 else -.435)
		m.beam(joint,elbow,.104,.082,fur)
		m.oval(elbow,Vector3.ONE*.087,fur)
		m.beam(elbow,palm,.09,.056,fur)
		m.oval(palm,Vector3(.084,.104,.086),fur)
		for i in [-1,0,1]:
			var digit=Vector3(.033*s,-.062,.044*i) if relaxed else Vector3(-.05*s,.049*i,-.047)
			m.oval(palm+digit,Vector3(.041,.064,.038) if relaxed else Vector3(.065,.035,.045),fur.lightened(.092),7,4)
		m.oval(palm+Vector3(-.069*s,.012,.016),Vector3(.045,.058,.049),fur,8,4)

# Partial rings leave a natural V opening down the chest instead of
# stretching a full cylinder across the cream belly.
static func waistcoat(m,fur,colors,custom,flying):
	var cloth=Color(colors[0])
	var trim=colors[1]
	var scarf=Color(colors[2])
	m.oval(Vector3(0,.67,0),Vector3(.292,.449,.259),fur,14,8)
	m.oval(Vector3(0,.649,-.13),Vector3(.207,.383,.151),CREAM,14,8)
	if flying:
		for s in [-1,1]:
			m.oval(Vector3(.28*s,.731,.068),Vector3(.104,.296,.13),CREAM,10,6,s*.28)
	var last=[]
	for section in [[.478,.35,.65],[.503,.347,.64],[.595,.314,.49],[.792,.307,.41],[.984,.351,.54],[1.048,.28,.65]]:
		var row=[]
		for j in 17:
			var a=lerpf(section[2],TAU-section[2],j/16.)
			row.append(Vector3(sin(a)*section[1],section[0],-cos(a)*section[1]*.89))
		if last:
			for j in 16:
				m.quad(last[j],last[j+1],row[j+1],row[j],trim if section[0]==.503 else cloth.darkened(.105*abs(sin(j))))
			for j in [0,16]: m.beam(last[j],row[j],.014,.014,trim,5)
		last=row
	m.beam(Vector3(0,.563,0),Vector3(0,.644,0),.332,.328,LEATHER,16)
	buckle(m,Vector3(0,.602,-.343),1.)
	if custom: return
	for s in [-1,1]:
		m.beam(Vector3(.261*s,.733,-.147),Vector3(.259*s,1.032,-.211),.051,.055,LEATHER)
		m.beam(Vector3(.259*s,1.032,-.211),Vector3(.268*s,1.009,.259),.055,.057,LEATHER)
		buckle(m,Vector3(.263*s,.85,-.244),.78)
		var root=Vector3(.036*s,.964,-.329)
		lock(m,root,root+Vector3(.189*s,.042,.043),Vector3(.249*s,1.085,-.128),.059,.054,scarf)
		lock(m,root,root+Vector3(.096*s,-.062,-.029),root+Vector3(.135*s,-.163+.043*s,-.023),.051,.028,scarf)
	m.oval(Vector3(0,1.034,0),Vector3(.357,.096,.333),scarf.darkened(.15),16,7)
	m.oval(Vector3(0,.965,-.341),Vector3(.062,.065,.054),scarf)

# Loose skin under each foreleg. The pale scallops sit below the leaf spar.
static func patagium(m,fur):
	for s in [-1,1]:
		var root=Vector3(.235*s,.46,.064)
		var wrist=Vector3(.56*s,.82,.036)
		var rib=Vector3(.342*s,.905,-.033)
		var last=wrist
		for j in range(1,7):
			var t=j/6.0
			var hem=wrist.lerp(root,t)+Vector3(.11*s,.0,.127)*sin(PI*t)
			m.tri(rib,last,hem,CREAM.darkened(.054*(j%2)))
			m.beam(last,hem,.021,.018,fur,5)
			last=hem

static func buckle(m,p,size):
	m.block(p,Vector3(.142,.12,.036)*size,BRASS)
	m.block(p+Vector3.FORWARD*.021*size,Vector3(.094,.075,.017)*size,LEATHER)
	m.block(p+Vector3(.044,0,-.036)*size,Vector3(.062,.014,.01)*size,BUCKLE)

# Front-to-back mirrored brass acorn for the beret and the rucksack clasp.
static func acorn(m,p,size,side,silver=false):
	var metal=Color("bad6f3a0") if silver else BRASS
	m.oval(p,Vector3(.074,.099,.044)*size,metal)
	m.oval(p+Vector3.UP*.06*size,Vector3(.09,.054,.05)*size,metal.darkened(.28))
	m.beam(p+Vector3.UP*.092*size,p+Vector3(.021,.142,0)*size,.019*size,.016*size,metal,6)
	for j in [-1,0,1]:
		m.oval(p+Vector3(.041*j,.066,(.047-.006*abs(j))*side)*size,Vector3(.014,.014,.01)*size,metal,6,3)
	m.oval(p+Vector3(-.028,-.017,.039*side)*size,Vector3(.01,.044,.007)*size,BUCKLE,6,4,-.12)

static func pack(m,species,colors):
	var black=species=="Black"
	var grey=species=="Grey"
	var body=Color({"Black":"262142","Grey":"a66727","Fox":"59642b"}.get(species,"89742c"))
	var strap=Color(colors[1]) if black else Color("723b1f")
	var trim=Color("bda3ff") if black else BUCKLE
	var roll=grey or species=="Flying"
	var w=.322 if grey or species=="Fox" else .273
	m.block(Vector3(0,.786,.344),Vector3(w*2,.536,.293),body.darkened(.13))
	m.block(Vector3(0,.759,.478),Vector3(1.82*w,.442,.151),body)
	m.block(Vector3(0,.93,.509),Vector3(1.89*w,.183,.133),body.lightened(.055),Vector3(-.191,0,0))
	for s in [-1,1]:
		var x=w*.691*s
		m.beam(Vector3(.093*s,1.026,.364),Vector3(.082*s,1.116,.364),.018,.016,BRASS)
		m.block(Vector3(x,.785,.564),Vector3(.054,.443,.043),strap)
		m.block(Vector3(x,.812,.587),Vector3(.072,.064,.021),BRASS)
		for j in 4:
			m.beam(Vector3(w*.868*s,.626+.057*j,.551),Vector3(w*.868*s,.658+.057*j,.551),.006,.006,trim,4)
		if grey or species=="Fox":
			m.block(Vector3((w+.014)*s,.722,.358),Vector3(.128,.245,.181),body.lightened(.12))
			m.block(Vector3((w+.014)*s,.782,.365),Vector3(.141,.093,.193),strap)
	m.beam(Vector3(-.081,1.116,.364),Vector3(.081,1.116,.364),.027,.027,strap)
	m.block(Vector3(0,.816,.569),Vector3(.086,.196,.036),strap)
	acorn(m,Vector3(0,.78,.603),1.07,1,black)
	if roll:
		var cloth=Color("0e9094" if grey else "d63c29")
		m.beam(Vector3(-.379,1.086,.436),Vector3(.379,1.086,.436),.104,.104,cloth,12)
		for s in [-1,1]:
			m.beam(Vector3(.2*s,1.086,.436),Vector3(.264*s,1.086,.436),.113,.113,LEATHER,12)
			for j in 3:
				var point=Vector3((.378+.008*j)*s,1.086,.436)
				var radius=.087-.029*j
				m.beam(point,point+Vector3(.009*s,0,0),radius,radius,cloth.darkened(.32 if j%2==0 else -.12),10)

static func headpiece(m,species,fur,colors):
	var cloth=Color(colors[0])
	if species=="Black":
		for j in 5:
			var p=Vector3(.084*j-.164,.31,-.13)
			lock(m,p,p+Vector3(.004,.166,-.128),p+Vector3(.164,.181+.063*sin(.95*j),.071),.085,.127,fur.lightened(.022*j))
	elif species=="Grey":
		m.oval(Vector3(0,.279,.013),Vector3(.44,.236,.424),cloth,18,9)
		m.oval(Vector3(0,.518,.014),Vector3(.046,.025,.045),cloth.lightened(.23))
		m.oval(Vector3(0,.259,-.353),Vector3(.394,.04,.236),cloth.darkened(.14),16,6)
		m.oval(Vector3(0,.346,-.39),Vector3(.094,.096,.027),"ece5b2",12)
		m.oval(Vector3(.006,.351,-.417),Vector3(.037,.069,.012),"77ab24",10,6,.63)
		m.beam(Vector3(-.044,.302,-.432),Vector3(.026,.37,-.432),.006,.003,"2e4b1f",6)
	elif species=="Fox":
		m.oval(Vector3(0,.278,0),Vector3(.454,.091,.432),INK,16)
		m.oval(Vector3(.044,.368,0),Vector3(.509,.154,.451),"c52b2b",18,8,.132)
		acorn(m,Vector3(-.109,.374,-.438),.769,-1)
	elif species=="Flying":
		m.beam(Vector3(0,.208,0),Vector3(0,.314,0),.432,.393,LEATHER,20)
		m.beam(Vector3(-.17,.323,-.319),Vector3(.17,.323,-.319),.035,.035,BRASS)
		for s in [-1,1]:
			var lens=Vector3(.17*s,.322,-.316)
			m.oval(lens,Vector3(.164,.146,.093),"51261d",14,7)
			m.oval(lens+Vector3.FORWARD*.041,Vector3(.148,.135,.089),BRASS,14,8)
			m.oval(lens+Vector3.FORWARD*.081,Vector3(.125,.11,.075),Color("0e7bafa0"),14,8)
			m.oval(lens+Vector3(-.019,.029,-.148),Vector3(.065,.027,.012),"7eefff",9,5,.43)
			m.oval(lens+Vector3(-.052,.054,-.139),Vector3.ONE*.019,"ffffff",7,4)
	else:
		for j in 3:
			var base=Vector3(.109*j-.121,.33,-.126)
			lock(m,base,base+Vector3(.025,.103,-.081),base+Vector3(.128,.156-.025*j,-.036),.061,.092,fur)
		var band=cloth.lightened(.075)
		m.beam(Vector3(0,.187,0),Vector3(0,.311,0),.445,.386,cloth,24)
		m.beam(Vector3(0,.214,0),Vector3(0,.256,0),.444,.421,band,24)
		var knot=Vector3(.404,.231,-.12)
		for j in [-1,1]:
			lock(m,knot,knot+Vector3(.164,.164*j-.041,.015),knot+Vector3(.338,.126*j-.062,.064),.089,.052,band)
		m.oval(knot,Vector3(.073,.096,.087),band,10,6,.27)
