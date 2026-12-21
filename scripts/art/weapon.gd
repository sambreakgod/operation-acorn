extends RefCounted
const GOLD="ffd324"
const INK="211733"
const BELT="6a3530"
const CREAM="ffe7a8"
const CANVAS="167876"

const LENGTH={"Pistol":.38,"Rifle":.85,"Scatter":.71,"Royal":1.05,"Tactical":.64,
	"Launcher":.51,"Precision":1.13,"Cannon":.88,"Blaster":.55}

static func flare(gun,id):
	if id not in LENGTH: return null
	var m=Carve.new()
	var color="4ffbff" if id in ["Cannon","Blaster"] else "ff9424"
	for i in 7:
		var v=Vector3.RIGHT.rotated(Vector3.FORWARD,i*TAU/7)
		m.beam(Vector3.ZERO,v*(.14 if i%2 else .23)+Vector3.FORWARD*.16,.078,.002,color,4)
	m.beam(Vector3.ZERO,Vector3.FORWARD*.46,.106,.003,"fff9c4",6)
	var node=m.attach(gun,Vector3(0,.12,-LENGTH[id]-.2))
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.hide()
	return node

static func build(id,gear):
	var m=Carve.new()
	m.beam(Vector3(0,-.17,-.1),Vector3(0,.154,-.118),.059,.05,BELT)
	if id in ["Sling","Bow"]:
		m.beam(Vector3(0,.025,-.105),Vector3(0,.015,-.445),.069,.05,"ae6231")
		m.beam(Vector3(0,-.139,-.101),Vector3(0,.015,-.389),.045,.038,BELT)
		for j in 3:
			var band=Vector3(0,.023,-.142-j*.115)
			m.beam(band,band+Vector3.FORWARD*.024,.074,.074,GOLD)
	if id=="Bow":
		for side in [-1,1]:
			var joint=Vector3(0,side*.44,-.49)
			var tip=Vector3(0,side*.68,-.28)
			m.beam(Vector3(0,0,-.44),joint,.038,.026,"914a23")
			m.beam(joint,tip,.027,.017,"c88c49")
			m.beam(tip,Vector3(0,.056,-.08),.008,.007,CREAM,4)
		m.beam(Vector3(0,.056,-.09),Vector3(0,.056,-.88),.017,.016,BELT)
		m.beam(Vector3(0,.056,-.79),Vector3(0,.056,-.94),.061,.001,INK,4)
	elif id=="Sling":
		for side in [-1,1]:
			var tip=Vector3(side*.147,.31,-.45)
			m.oval(tip,Vector3.ONE*.039,GOLD,7,4)
			m.beam(Vector3(0,.01,-.426),tip,.045,.029,"94522f")
			m.beam(tip,Vector3(0,.19,-.09),.014,.011,GOLD)
		m.oval(Vector3(0,.187,-.09),Vector3.ONE*.07,"44454b")
	else:
		var length=LENGTH[id]
		var color=GOLD if id=="Royal" else "36353b"
		m.block(Vector3(0,.11,-.237),Vector3(.16,.158,.438),color)
		m.beam(Vector3(0,.12,-.29),Vector3(0,.12,-length-.18),.067,.063,color)
		m.beam(Vector3(0,.12,-length-.14),Vector3(0,.12,-length-.2),.075,.075,GOLD)
		m.block(Vector3(0,.21,-.204),Vector3(.054,.054,.09),GOLD)
		if id in ["Blaster","Cannon","Launcher"]:
			var radius=.151 if id=="Cannon" else .112
			m.beam(Vector3(0,.11,-.31),Vector3(0,.11,-length-.19),radius,radius,"353f3b",12)
			for i in 5:
				var p=Vector3(0,.11,-.33-i*(length-.23)/4)
				m.beam(p,p+Vector3.FORWARD*.042,radius+.013,radius+.013,{"Blaster":"60fffb","Cannon":"cc82ff","Launcher":"ed8425"}[id],12)
		elif id=="Scatter":
			m.beam(Vector3(0,.012,-.3),Vector3(0,.012,-.86),.061,.061,BELT)
			for i in 6: m.oval(Vector3(0,.03,-.54-i*.041),Vector3(.094,.1,.04),"b16332")
		elif id!="Pistol":
			if id=="Precision":
				m.beam(Vector3(0,.276,-.105),Vector3(0,.276,-.659),.083,.098,INK)
				m.beam(Vector3(0,.276,-.652),Vector3(0,.276,-.68),.101,.102,GOLD)
			if id=="Tactical": m.block(Vector3(0,.131,-.557),Vector3(.186,.19,.292),CANVAS)
			m.block(Vector3(0,-.048,-.302),Vector3(.102,.236,.117),BELT)
			m.beam(Vector3(0,.25,-.1),Vector3(0,.25,-.44),.058,.069,CANVAS)
	var handmade=id in ["Bow","Sling"]
	if gear.has("Sight"):
		var p=Vector3(.085 if handmade else 0,.206 if handmade else .37,-.29)
		m.beam(p+Vector3.DOWN*(.206 if handmade else .16),p,.042,.042,INK)
		m.beam(p+Vector3.BACK*.106,p+Vector3.FORWARD*.106,.082,.08,"1db6b2",12)
		m.beam(p+Vector3.BACK*.11,p+Vector3.BACK*.114,.06,.06,"abffff",12)
	if gear.has("Grip"):
		for i in 5:
			var p=Vector3(0,-.16+i*.04,-.104)
			m.beam(p,p+Vector3.UP*.036,.079,.078,"ff7432" if i%2 else "98422f")
	if gear.has("Quick loader"):
		m.block(Vector3(.082,-.031,-.24),Vector3(.12,.19,.145),"2772b8")
		for i in 3:
			m.block(Vector3(.148,-.071+i*.042,-.24),Vector3(.019,.021,.106),"87fbff")
	if gear.has("Moss wrap"):
		for i in 4:
			var p=Vector3(0,.077 if handmade else .12,-.335-i*.036)
			var radius=.085 if handmade else .121
			m.beam(p,p+Vector3.FORWARD*.036,radius,radius,"85bf3c" if i%2 else "488d42",10)
	if gear.has("Royal resin"):
		for side in [-1,1]:
			var p=Vector3(.107*side,.106,-.18)
			m.block(p,Vector3(.06,.115,.115),GOLD,Vector3(.785,0,0))
			m.oval(p+Vector3.RIGHT*side*.03,Vector3(.029,.044,.044),"ff4e86",8,4)
	return m
