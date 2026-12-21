extends MeshInstance3D

# Camera-local geometry. One unit at depth one spans half the screen height.
# Keep the entire model inside the player's collision radius near walls.
const INK="422317"
const BARK="773c20"
const Forest=preload("res://scripts/art/forest_gear.gd")
const Craft=preload("res://scripts/art/woodcraft.gd")
const BRASS="ffc242"
const WOOD="a64d29"
const MINT="57ffe2"
var current=""
var optic=false
var sight_meshes={}

func present(camera,id,gear,blend,kick):
	visible=blend>.01
	if not visible: return
	var fitted=gear.has("Sight")
	if current!=id or optic!=fitted:
		current=id
		optic=fitted
		var key=id+("|sight" if fitted else "")
		if not sight_meshes.has(key):
			var m=Carve.new()
			if id=="Sling": sling(m)
			elif id=="Bow": bow(m)
			else: barrel(m,id)
			if fitted and id!="Precision":
				ring(m,.31,1.45,MINT)
				for side in [-1,1]:
					var root=Vector3(side*.32,-.08,-1.45)
					Forest.leaf(m,root,root+Vector3(side*.175,.16,0),Vector3(side*.058,-.047,0),"b4df46")
					m.beam(Vector3(side*.307,0,-1.42),Vector3(side*.204,0,-1.42),.021,.008,BRASS,6)
			sight_meshes[key]=m.bake()
		mesh=sight_meshes[key]
		cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var unit=.055
	var half_height=unit*tan(deg_to_rad(camera.fov*.5))
	scale=Vector3(half_height,half_height,unit)
	position.y=-half_height*3.6*(1-blend)
	kickback(kick)

func kickback(amount):
	# Move along the optical axis only. Keep the notch and optic concentric
	# with the aiming point and the closest brass clear of the near plane.
	position.z=scale.z*amount*(.10 if current=="Precision" or optic else .14)

func ring(m,radius,depth,tint):
	Craft.tube(m,Vector3.FORWARD*depth,[[0,radius+.027],[-.023,radius+.014,INK],
		[-.025,radius+.006,BRASS],[-.025,radius-.006,tint],[-.023,radius-.02,INK],
		[.028,radius-.027,INK],[.028,radius+.027,BARK],[0,radius+.027,INK]],36)
	m.block(Vector3(0,-radius-.095,-depth),Vector3(.19,.19,.09),BARK)

func sling(m):
	m.beam(Vector3(-.85,-1.8,-1.52),Vector3(-.12,-.91,-1.73),.32,.22,"187c76")
	for finger in 3:
		m.oval(Vector3(-.03,-.92-finger*.154,-1.77),Vector3(.263,.113,.172),"58322d")
	m.beam(Vector3(0,-1.4,-2),Vector3(0,-.62,-2.3),.23,.14,WOOD)
	for side in [-1,1]:
		var fork=Vector3(side*.58,.27,-2.4)
		m.beam(Vector3(0,-.77,-2.3),fork,.155,.082,"ce7035")
		m.beam(fork-Vector3(side*.095,.17,0),fork,.113,.105,"e93821")
		m.oval(fork,Vector3.ONE*.115,BRASS)
		m.beam(fork,Vector3(side*.13,-.35,-.98),.033,.04,BRASS)
	m.oval(Vector3(0,-.4,-1),Vector3(.23,.17,.12),"653631")
	m.oval(Vector3(0,-.32,-1.04),Vector3.ONE*.155,"ffa936")

func bow(m):
	for side in [-1,1]:
		var end=Vector3(.64,side*2.35,-1.92)
		m.beam(Vector3(.38,0,-2.2),end,.115,.056,WOOD)
		m.beam(end,Vector3(0,-.34,-.95),.013,.012,"ffe8ac")
		m.beam(Vector3(.38,side*.28,-2.2),Vector3(.39,side*.36,-2.2),.13,.13,BRASS)
	m.beam(Vector3(0,-.38,-.9),Vector3(0,-.26,-3),.047,.037,"f0ae52")
	m.beam(Vector3(0,-.26,-2.92),Vector3(0,-.216,-3.26),.062,.117,"df2f19",10)
	m.beam(Vector3(0,-.216,-3.26),Vector3(0,-.209,-3.32),.128,.131,"ff6b42",10)
	for s in [-1,1]:
		var p=Vector3(.41,.58*s,-2.19)
		m.beam(p,p+Vector3.UP*.167*s,.129,.127,"92b72b")

func barrel(m,id):
	if id=="Precision":
		ring(m,.71,1.23,BRASS)
		ring(m,.783,1.24,BARK)
		m.block(Vector3(0,-1.19,-1.21),Vector3(.59,.61,.24),INK)
		for side in [-1,1]:
			m.block(Vector3(.77*side,0,-1.23),Vector3(.184,.24,.16),BARK)
			m.block(Vector3(.82*side,0,-1.23),Vector3(.05,.25,.176),BRASS)
			Forest.leaf(m,Vector3(.69*side,-.32,-1.21),Vector3(1.04*side,-.18,-1.23),Vector3(.046*side,.104,0),"9dcf32")
		return
	var palette=Craft.WOODS[id]
	var accent=palette[2]
	var length=2.18 if id=="Pistol" else 3.48
	var base=Vector3(0,-.57,-.89)
	var front=Vector3(0,-.5,-length)
	m.beam(base,front,.346,.226,palette[0],12)
	for i in 3:
		var p=base.lerp(front,.13+.29*i)
		var r=.373-i*.039
		m.beam(p,p+Vector3.FORWARD*.124,r,r,palette[1] if i==1 else BRASS,12)
	# Raised trim on the round back plate under the notch.
	Craft.tube(m,base,[[-.014,0],[-.014,.228,palette[1]],[-.011,.25,BRASS],
		[-.012,.275,"ffbf32"],[-.004,.293,WOOD],[.009,.31,palette[0]]],16)
	for side in [-1,1]:
		var p=Vector3(.218*side,-.62,-.92)
		m.beam(p,p+Vector3(.132*side,-.56,.052),.097,.134,palette[0])
		match id:
			"Royal","Rifle","Pistol":
				Forest.leaf(m,p,p+Vector3(.324*side,.24,-.06),Vector3(.061*side,-.073,.061),BRASS)
			"Scatter":
				var offset=Vector3(.236*side,-.033,0)
				m.beam(base+offset,front+offset,.147,.139,palette[1],10)
				m.beam(base+offset,base+offset+Vector3.BACK*.039,.153,.151,BRASS,10)
			"Tactical":
				for i in 5:
					m.oval(p+Vector3(.138*side,.195-.084*i,-.134),Vector3(.083,.075,.103),"c52180" if i%2 else "83175b",7,4)
			"Thorn":
				for i in 3:
					var v=p+Vector3(.117*side,.208*i,-.45*i)
					m.beam(v,v+Vector3(side*.182,.101,-.134),.082,.006,"ffdf91",7)
			"Cannon":
				var cap=p+Vector3(.167*side,.318,-.217)
				m.beam(p,cap,.071,.054,"ffe7b4")
				m.oval(cap,Vector3(.143,.088,.128),palette[1],9,4)
				m.oval(cap+Vector3.UP*.072,Vector3(.041,.026,.052),"ffe9b7",7,4)
			"Blaster":
				var tip=Vector3(.486*side,-.204,-1.571)
				m.beam(p,tip,.035,.022,BRASS)
				m.oval(tip,Vector3.ONE*.079,accent,8,4)
	if id in ["Pistol","Royal","Launcher"]:
		Forest.nut(m,base+Vector3.BACK*.061,.097,"ffbe20",BRASS)
	elif id in ["Blaster","Cannon"]:
		m.oval(base+Vector3.BACK*.06,Vector3(.108,.114,.097),accent)
	if not optic:
		# Open rear notch and bright front post just beneath the point of aim.
		for side in [-1,1]:
			m.block(Vector3(.168*side,-.213,-1.28),Vector3(.165,.29,.11),BARK)
			m.block(Vector3(.135*side,-.105,-1.218),Vector3(.068,.04,.018),MINT)
		m.block(Vector3(0,-.182,-length),Vector3(.117,.24,.12),INK)
		m.oval(Vector3(0,-.09,-length+.07),Vector3.ONE*.048,accent)
