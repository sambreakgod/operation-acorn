extends MeshInstance3D

# Camera-local geometry. One unit at depth one spans half the screen height.
# Keep the entire model inside the player's collision radius near walls.
const INK="422317"
const BARK="773c20"
const Forest=preload("res://scripts/art/forest_gear.gd")
const EDGE="92725c"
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
	position=Vector3(0,-half_height*3.6*(1-blend),unit*.065*kick)

func ring(m,radius,depth,tint):
	for i in 40:
		var a=Vector2.from_angle(i*TAU/40)*radius
		var b=Vector2.from_angle((i+1)*TAU/40)*radius
		var start=Vector3(a.x,a.y,-depth)
		var finish=Vector3(b.x,b.y,-depth)
		m.beam(start,finish,.026,.026,INK,6)
		m.beam(start+Vector3.BACK*.025,finish+Vector3.BACK*.025,.006,.006,tint,5)
	m.block(Vector3(0,-radius-.095,-depth),Vector3(.19,.19,.09),BARK)

func sling(m):
	m.beam(Vector3(-.85,-1.8,-1.52),Vector3(-.12,-.91,-1.73),.32,.22,"187c76")
	for finger in 3:
		m.oval(Vector3(-.03,-.92-finger*.154,-1.77),Vector3(.263,.113,.172),"58322d")
	m.beam(Vector3(0,-1.4,-2),Vector3(0,-.62,-2.3),.23,.14,WOOD)
	for side in [-1,1]:
		var fork=Vector3(side*.58,.27,-2.4)
		m.beam(Vector3(0,-.77,-2.3),fork,.155,.082,"ce7035")
		m.beam(fork-Vector3(side*.095,.17,0),fork,.113,.105,INK)
		m.oval(fork,Vector3.ONE*.115,BRASS)
		m.beam(fork,Vector3(side*.13,-.35,-.98),.033,.04,BRASS)
	m.oval(Vector3(0,-.4,-1),Vector3(.23,.17,.12),"653631")
	m.oval(Vector3(0,-.32,-1.04),Vector3.ONE*.155,EDGE)

func bow(m):
	for side in [-1,1]:
		var end=Vector3(.64,side*2.35,-1.92)
		m.beam(Vector3(.38,0,-2.2),end,.115,.056,WOOD)
		m.beam(end,Vector3(0,-.34,-.95),.013,.012,"ffe8ac")
		m.beam(Vector3(.38,side*.28,-2.2),Vector3(.39,side*.36,-2.2),.13,.13,BRASS)
	m.beam(Vector3(0,-.38,-.9),Vector3(0,-.26,-3),.047,.037,"f0ae52")
	m.beam(Vector3(0,-.26,-2.92),Vector3(0,-.135,-3.38),.12,.001,BARK,4)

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
	var palette=preload("res://scripts/art/woodcraft.gd").WOODS[id]
	var accent=palette[2]
	var length=2.18 if id=="Pistol" else 3.48
	var base=Vector3(0,-.57,-.89)
	m.beam(base,Vector3(0,-.5,-length),.346,.226,palette[0],12)
	# Growth rings around the exposed cut end of the branch.
	for i in 6:
		var end=base+Vector3.BACK*i*.006
		var radius=.283-i*.044
		m.beam(end,end+Vector3.BACK*.006,radius,radius,[palette[1],"eda557"][i%2],12)
	for j in 10:
		var d=Vector3.RIGHT.rotated(Vector3.BACK,j*TAU/10)
		m.beam(base+d*.34,Vector3(0,-.5,-length)+d*.217,.012,.004,palette[1],5)
	for i in 5:
		var t=i/5.0
		var pos=base.lerp(Vector3(0,-.5,-length),t+.1)
		var radius=.365-t*.13
		m.beam(pos,pos+Vector3.FORWARD*.051,radius,radius,accent if id in ["Cannon","Blaster"] else ("c79041" if i%2 else "86af36"),12)
	for side in [-1,1]:
		var p=Vector3(.218*side,-.62,-.92)
		Forest.leaf(m,p,p+Vector3(.357*side,.26,-.06),Vector3(.076*side,-.019,.123),accent)
		Forest.leaf(m,p,p+Vector3(.304*side,-.13,-.04),Vector3(.057*side,.096,.095),"7dbb2c")
		m.beam(p,p+Vector3(.132*side,-.56,.052),.097,.134,palette[0])
	if id in ["Pistol","Royal","Launcher"]:
		Forest.nut(m,base+Vector3.BACK*.061,.089,palette[1])
	elif id=="Scatter":
		for i in 3:
			for side in [-1,1]:
				m.oval(Vector3(side*.29,-.69-i*.087,-.87),Vector3(.097,.084,.13),"bc602a" if i%2 else BARK,7,4)
	elif id in ["Blaster","Cannon"]:
		m.oval(base+Vector3.BACK*.06,Vector3(.108,.114,.097),accent)
	if not optic:
		# Open rear notch and bright front post just beneath the point of aim.
		for side in [-1,1]:
			m.block(Vector3(.168*side,-.213,-1.28),Vector3(.165,.29,.11),BARK)
			m.block(Vector3(.135*side,-.105,-1.218),Vector3(.068,.04,.018),MINT)
		m.block(Vector3(0,-.182,-length),Vector3(.117,.24,.12),INK)
		m.oval(Vector3(0,-.09,-length+.07),Vector3.ONE*.048,accent)
