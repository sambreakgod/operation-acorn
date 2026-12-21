extends RefCounted
const Craft=preload("res://scripts/art/woodcraft.gd")
const Forest=preload("res://scripts/art/forest_gear.gd")
const GOLD="ffb426"
const INK="452619"
const BELT="6a3530"
const CREAM="ffe7a8"

const LENGTH={"Thorn":.89,"Pistol":.38,"Rifle":.85,"Scatter":.71,"Royal":1.05,"Tactical":.64,
	"Launcher":.51,"Precision":1.13,"Cannon":.88,"Blaster":.55}

# Bodies and attachments share immutable geometry across players, loot and bots.
# Only cache a bounded set of modified guns. Never share a node or its recoil.
static var stock={}
static var fitted={}
static var flashes={}

static func mesh_for(id,gear):
	var key=id
	for part in Catalog.PARTS:
		if gear.has(part): key+="|"+part
	if key==id:
		if not stock.has(id): stock[id]=build(id,gear).bake()
		return stock[id]
	if not fitted.has(key):
		if fitted.size()>=12: fitted.erase(fitted.keys()[0])
		fitted[key]=build(id,gear).bake()
	return fitted[key]

static func mount(parent,id,gear):
	var node=MeshInstance3D.new()
	node.mesh=mesh_for(id,gear)
	parent.add_child(node)
	return node

static func flare(gun,id):
	if id not in LENGTH: return null
	var color="4ffbff" if id in ["Cannon","Blaster"] else "ff9424"
	if not flashes.has(color): flashes[color]=flash_mesh(color)
	var node=MeshInstance3D.new()
	node.mesh=flashes[color]
	node.position=Vector3(0,.12,-LENGTH[id]-.2)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.hide()
	gun.add_child(node)
	return node

static func flash_mesh(color):
	var m=Carve.new()
	for i in 7:
		var v=Vector3.RIGHT.rotated(Vector3.FORWARD,i*TAU/7)
		m.beam(Vector3.ZERO,v*(.14 if i%2 else .23)+Vector3.FORWARD*.16,.078,.002,color,4)
	m.beam(Vector3.ZERO,Vector3.FORWARD*.46,.106,.003,"fff9c4",6)
	var mesh=m.bake()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.surface_set_material(0,mat)
	return mesh

static func build(id,gear):
	var m=Carve.new()
	m.beam(Vector3(0,-.17,-.1),Vector3(0,.154,-.118),.059,.05,BELT)
	if id in ["Sling","Bow"]:
		m.beam(Vector3(0,.025,-.105),Vector3(0,.015,-.445),.069,.05,"ae6231")
		m.beam(Vector3(0,-.139,-.101),Vector3(0,.015,-.389),.045,.038,BELT)
		for j in 3:
			var band=Vector3(0,.023,-.142-j*.115)
			m.beam(band,band+Vector3.FORWARD*.024,.074,.074,GOLD)
		for i in 4:
			var band=Vector3(0,-.16+i*.041,-.1-i*.002)
			m.beam(band,band+Vector3.UP*.037,.067,.065,"ec3621" if i%2 else "ae221c")
	if id=="Bow":
		for side in [-1,1]:
			var prev=Vector3(0,0,-.44)
			for i in range(1,7):
				var t=i/6.0
				var next=Vector3(0,side*t*.68,-.44-.073*sin(t*PI)+.161*t*t)
				m.beam(prev,next,.048-.019*t,.044-.019*t,"a64e22")
				if i in [2,4,6]:
					m.beam(prev,prev.lerp(next,.31),.059-.018*t,.059-.018*t,CREAM if i==6 else "9fc92a")
				prev=next
			m.beam(prev,Vector3(0,.056,-.08),.008,.007,CREAM,5)
			Forest.leaf(m,prev,prev+Vector3(.018,.08*side,-.237),Vector3(0,.073,.018),"87c932")
			var tail=Vector3(0,.056,-.235)
			Forest.leaf(m,tail,tail+Vector3(0,.083*side,.167),Vector3(.025,.057,0),"a9cf22")
		m.beam(Vector3(0,.056,-.072),Vector3(0,.056,-.91),.022,.019,INK)
		Craft.pinecone(m,Vector3(0,.056,-.755),.111,.078)
		Craft.tube(m,Vector3(0,.056,-.859),[[0,.048],[.072,.105,"fa3226"],[.093,.104,"ff7061"],[.066,.085,"c62221"],[.032,0,"9f1820"]])
	elif id=="Sling":
		for side in [-1,1]:
			var fork=Vector3(side*.122,.154,-.45)
			var tip=Vector3(side*.18,.358,-.45)
			m.beam(Vector3(0,.01,-.426),fork,.068,.049,"914022")
			m.beam(fork,tip,.052,.045,"c1662c")
			m.beam(fork.lerp(tip,.46),fork.lerp(tip,.86),.058,.06,"df311c")
			var eye=fork.lerp(tip,.65)+Vector3.BACK*.048
			m.oval(eye,Vector3.ONE*.036,GOLD,7,4)
			m.beam(eye,Vector3(side*.064,.19,-.09),.019,.015,"ffb419")
		var base=Vector3(.083,.119,-.444)
		Forest.leaf(m,base,base+Vector3(.196,.07,-.05),Vector3(.02,.055,.009),"9aca25")
		m.oval(Vector3(0,.182,-.068),Vector3(.113,.077,.067),BELT,9,5)
		m.oval(Vector3(0,.211,-.109),Vector3.ONE*.07,"f8ae39",8,4)
	else:
		Craft.gun(m,id,LENGTH[id])
	var handmade=id in ["Bow","Sling"]
	if gear.has("Sight"):
		# The rifles already have a telescope. Upgrade its eyepiece in place.
		if id in ["Precision","Rifle"]:
			var p=Vector3(0,.317,.042) if id=="Precision" else Vector3(0,.308,-.119)
			Craft.tube(m,p,[[-.054,0],[-.054,.073,"6affff"],[-.053,.101,"10afac"],[.028,.101,GOLD],[.031,.072,"20a8a3"]])
		else:
			# Tall ornamentation leaves room for an offset sight on the far side.
			var raised=id in ["Launcher","Royal","Cannon"]
			var p=Vector3(.085 if handmade else 0,.206 if handmade else .359,-.175)
			if raised:
				p.x=.202
				m.beam(Vector3(0,.197,-.278),Vector3(.202,.211,-.278),.038,.038,BELT)
			Craft.scope(m,p,.273,.082)
	if gear.has("Grip"):
		for i in 5:
			var p=Vector3(0,-.16+i*.04,-.104)
			m.beam(p,p+Vector3.UP*.036,.079,.078,"ff7432" if i%2 else "98422f")
	if gear.has("Quick loader"):
		m.block(Vector3(.082,-.031,-.24),Vector3(.12,.19,.145),"77452b")
		for i in 3:
			m.block(Vector3(.148,-.071+i*.042,-.24),Vector3(.019,.021,.106),"ffbd49")
	if gear.has("Moss wrap"):
		for i in 4:
			var p=Vector3(0,.077 if handmade else .12,-.335-i*.036)
			var radius=.097 if handmade else (.221 if id in ["Scatter","Tactical"] else .162)
			m.beam(p,p+Vector3.FORWARD*.036,radius,radius,"85bf3c" if i%2 else "488d42",10)
	if gear.has("Royal resin"):
		for side in [-1,1]:
			var p=Vector3(.107*side,.106,-.18)
			m.block(p,Vector3(.06,.115,.115),GOLD,Vector3(.785,0,0))
			m.oval(p+Vector3.RIGHT*side*.03,Vector3(.029,.044,.044),"ff4e86",8,4)
	return m
