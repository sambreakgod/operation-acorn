extends MeshInstance3D

# Camera-local geometry. One unit at depth one spans half the screen height.
# Keep the entire model inside the player's collision radius near walls.
const INK="202039"
const STEEL="404963"
const EDGE="7787a1"
const BRASS="ffc242"
const WOOD="a64d29"
const MINT="57ffe2"
var current=""
var optic=false

func present(camera,id,gear,blend,kick):
	visible=blend>.01
	if not visible: return
	var fitted=gear.has("Sight")
	if current!=id or optic!=fitted:
		current=id
		optic=fitted
		var m=Carve.new()
		if id=="Sling": sling(m)
		elif id=="Bow": bow(m)
		else: barrel(m,id)
		if fitted and id!="Precision": ring(m,.25,1.45,MINT)
		mesh=m.bake()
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
	m.block(Vector3(0,-radius-.095,-depth),Vector3(.19,.19,.09),STEEL)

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
	m.beam(Vector3(0,-.26,-2.92),Vector3(0,-.135,-3.38),.12,.001,STEEL,4)

func barrel(m,id):
	if id=="Precision":
		ring(m,.71,1.23,BRASS)
		ring(m,.783,1.24,STEEL)
		m.block(Vector3(0,-1.19,-1.21),Vector3(.59,.61,.24),INK)
		for side in [-1,1]:
			m.block(Vector3(.77*side,0,-1.23),Vector3(.184,.24,.16),STEEL)
			m.block(Vector3(.82*side,0,-1.23),Vector3(.05,.25,.176),BRASS)
		return
	var accent={"Blaster":MINT,"Cannon":"df78ff","Launcher":"ff7735","Tactical":"20c1b3","Royal":"ffe260"}.get(id,BRASS)
	var length=2.18 if id=="Pistol" else 3.48
	var barrel_color=BRASS if id=="Royal" else STEEL
	m.beam(Vector3(0,-.5,-1.1),Vector3(0,-.5,-length),.27,.21,barrel_color,12)
	for i in 5:
		var p=Vector3(0,-.5,-1.42-i*(length-1.6)/4)
		m.beam(p,p+Vector3.FORWARD*.065,.278,.278,accent if i==4 or id in ["Cannon","Blaster"] else INK,12)
	m.block(Vector3(0,-.67,-1.06),Vector3(.61,.77,.46),INK)
	m.block(Vector3(0,-.69,-.82),Vector3(.49,.67,.052),barrel_color)
	for side in [-1,1]:
		m.block(Vector3(.34*side,-.76,-1.05),Vector3(.12,.6,.43),WOOD if id=="Scatter" else STEEL)
		for i in 3:
			m.block(Vector3(.34*side,-.58-i*.11,-.83),Vector3(.115,.045,.024),INK)
		m.oval(Vector3(.17*side,-.41,-.78),Vector3.ONE*.036,EDGE,8,4)
	m.block(Vector3(0,-.58,-.78),Vector3(.125,.125,.025),accent,Vector3(0,0,PI/4))
	if not optic:
		# Open rear notch and bright front post just beneath the point of aim.
		for side in [-1,1]:
			m.block(Vector3(.168*side,-.213,-1.28),Vector3(.165,.29,.11),STEEL)
			m.block(Vector3(.135*side,-.105,-1.218),Vector3(.068,.04,.018),MINT)
		m.block(Vector3(0,-.182,-length),Vector3(.117,.24,.12),INK)
		m.oval(Vector3(0,-.09,-length+.07),Vector3.ONE*.048,accent)
