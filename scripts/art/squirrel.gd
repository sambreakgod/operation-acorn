extends Node3D
const COATS={"Red":"f56321","Grey":"a3a9bc","Black":"393453","Flying":"c68945","Fox":"e4401e"}
const CREAM="ffe7a8"
const INK="211733"
const GOLD="ffd324"
const BELT="6a3530"
const CANVAS="167876"
var body=Node3D.new()
var head
var ears=[]
var feet=[]
var tail
var arms
var gun
var clock=0.0
var stride=0.0
var kick=0.0
var sting=0.0
var action=""
var lean=0.0
var fur
var current=""

func build(species,weapon):
	fur=Color(COATS[species])
	add_child(body)
	var m=Carve.new()
	m.oval(Vector3(0,0.7,0),Vector3(.33,.465,.29),fur)
	m.oval(Vector3(0,.7,-.15),Vector3(.27,.39,.2),CREAM)
	m.beam(Vector3(0,.51,0),Vector3(0,.63,0),.34,.35,BELT,14)
	m.block(Vector3(0,.57,-.339),Vector3(.15,.1,.035),GOLD)
	m.block(Vector3(0,.82,.32),Vector3(.59,.64,.32),CANVAS)
	m.block(Vector3(0,.76,.48),Vector3(.46,.34,.14),"4ebc88")
	m.block(Vector3(0,.85,.55),Vector3(.5,.105,.055),BELT)
	m.beam(Vector3(-.37,1.11,.37),Vector3(.37,1.11,.37),.12,.12,"86d74c",12)
	for i in [-1,1]:
		m.beam(Vector3(.19*i,1.1,-.19),Vector3(.2*i,.56,-.28),.052,.045,BELT)
		m.beam(Vector3(.23*i,1.1,.37),Vector3(.3*i,1.1,.37),.13,.13,BELT,12)
		m.block(Vector3(i*.14,.821,.58),Vector3(.072,.09,.024),GOLD)
		m.block(Vector3(i*.297,.6,-.14),Vector3(.13,.19,.18),CANVAS)
		# Quilted shoulder pads, radio harness and compression straps.
		m.oval(Vector3(.305*i,.95,-.038),Vector3(.143,.174,.196),CANVAS)
		m.block(Vector3(.202*i,.772,.563),Vector3(.058,.38,.024),"383831")
		for j in 3:
			m.block(Vector3(.308*i,.69+j*.09,.301),Vector3(.065,.044,.237),"848654")
		m.block(Vector3(.36*i,.676,.319),Vector3(.106,.213,.16),"333c35")
		m.block(Vector3(.36*i,.746,.321),Vector3(.121,.067,.18),"878459")
		m.oval(Vector3(.378*i,1.11,.37),Vector3(.018,.094,.094),"4a5438")
		m.oval(Vector3(.395*i,1.11,.37),Vector3(.012,.052,.052),"a3a271")
		var foot=Carve.new()
		foot.oval(Vector3(0,-.125,.035),Vector3(.165,.24,.17),fur)
		foot.oval(Vector3(0,-.36,-.08),Vector3(.14,.105,.235),BELT)
		for j in [-1,0,1]: foot.oval(Vector3(.065*j,-.37,-.252),Vector3(.045,.06,.09),INK,6,4)
		feet.append(foot.attach(self,Vector3(i*.18,.46,0)))
	m.beam(Vector3(0,.99,0),Vector3(0,1.13,0),.35,.32,"ef283a",14)
	m.beam(Vector3(-.24,1,-.2),Vector3(-.25,.73,-.32),.116,.02,"ff5234")
	m.block(Vector3(0,.737,.586),Vector3(.19,.171,.028),"ece2bb")
	for size in [Vector3(.115,.035,.02),Vector3(.035,.115,.02)]:
		m.block(Vector3(0,.737,.609),size,"ae3722")
	m.beam(Vector3(.352,.78,.313),Vector3(.52,1.64,.471),.019,.011,INK)
	m.beam(Vector3(.51,1.59,.459),Vector3(.53,1.69,.483),.024,.022,GOLD)
	m.attach(body)
	m=Carve.new()
	m.oval(Vector3.ZERO,Vector3(.44,.403,.392),fur,16,10)
	for i in [-1,1]:
		m.oval(Vector3(i*.23,-.108,-.13),Vector3(.235,.176,.234),fur.lightened(.13),12)
		m.oval(Vector3(i*.105,-.11,-.317),Vector3(.18,.132,.16),CREAM,12)
		m.oval(Vector3(i*.213,.012,-.315),Vector3(.119,.152,.082),INK,12,8,.17*i)
		m.oval(Vector3(i*.226,-.007,-.354),Vector3(.075,.096,.05),"8e4a22")
		m.oval(Vector3(i*.21,.015,-.377),Vector3(.055,.09,.034),"110f19")
		m.oval(Vector3(i*.19,.065,-.406),Vector3(.033,.039,.018),"ffffff")
		m.oval(Vector3(i*.237,-.023,-.406),Vector3(.014,.016,.009),"ffe7a8",6,4)
		m.oval(Vector3(i*.314,-.112,-.322),Vector3(.069,.031,.016),"ff9860",8,4)
		m.beam(Vector3(i*.107,.138,-.39),Vector3(i*.319,.21,-.295),.037,.018,BELT)
		for j in 3:
			m.beam(Vector3(.26*i,-.1,-.32),Vector3(.51*i,-.14+j*.056,-.35),.008,.002,BELT,4)
	m.oval(Vector3(0,-.054,-.469),Vector3(.088,.056,.053),INK)
	m.block(Vector3(0,-.235,-.404),Vector3(.088,.078,.033),CREAM)
	# Field cap, stitched band and brass rank insignia.
	m.oval(Vector3(0,.286,.014),Vector3(.45,.203,.411),CANVAS,16)
	m.beam(Vector3(0,.213,0),Vector3(0,.287,0),.44,.438,"154061",18)
	m.oval(Vector3(0,.222,-.306),Vector3(.387,.039,.228),"29a484",16)
	m.block(Vector3(0,.328,-.394),Vector3(.108,.108,.026),GOLD,Vector3(0,0,.785))
	for i in [-1,1]:
		m.oval(Vector3(.412*i,.039,.034),Vector3(.078,.143,.141),"242e2a")
		m.oval(Vector3(.462*i,.039,.034),Vector3(.05,.107,.109),"2b998c")
		m.beam(Vector3(.454*i,.032,.03),Vector3(.38*i,.281,.062),.024,.022,BELT)
	m.beam(Vector3(.456,.03,-.044),Vector3(.217,-.14,-.484),.016,.013,INK)
	m.oval(Vector3(.217,-.14,-.484),Vector3(.058,.032,.034),INK)
	head=m.attach(body,Vector3(0,1.395,-.058))
	for i in [-1,1]:
		var ear=Carve.new()
		ear.oval(Vector3.ZERO,Vector3(.117,.23,.092),fur,10,6,.22*i)
		ear.oval(Vector3(0,.01,-.043),Vector3(.081,.17,.063),"f69868",10,6,.22*i)
		ear.beam(Vector3(0,.138,0),Vector3(.096*i,.31,.01),.074,.003,fur.darkened(.33))
		ears.append(ear.attach(head,Vector3(.333*i,.393,.053)))
	m=Carve.new()
	brush(m)
	tail=m.attach(body,Vector3(0,.39,.13))
	tail.scale=Vector3.ONE*.91
	arms=Node3D.new()
	body.add_child(arms)
	arms.position=Vector3(.25,.926,-.35)
	m=Carve.new()
	for i in [-1,1]:
		var palm=Vector3(.02,-.032,-.1 if i==1 else -.435)
		m.beam(Vector3(.27*i-.25,.047,.33),palm,.109,.075,fur)
		m.oval(palm,Vector3(.088,.11,.089),BELT)
	m.attach(arms)
	equip(weapon)

# Transport a fluted cross section along the curl. Each lock overlaps
# the next ring, so the silhouette stays soft even from the side.
func brush(m):
	var spine=[
		Vector3.ZERO,Vector3(-.09,.02,.33),Vector3(-.27,.13,.63),
		Vector3(-.47,.37,.93),Vector3(-.61,.69,1.075),Vector3(-.69,1.04,1.09),
		Vector3(-.73,1.34,.98),Vector3(-.76,1.57,.75),Vector3(-.78,1.64,.49),
		Vector3(-.79,1.55,.27),Vector3(-.77,1.34,.12)]
	var widths=[.092,.137,.217,.308,.365,.39,.375,.316,.235,.125,.008]
	var last=[]
	var axis=Vector3.RIGHT
	for i in spine.size():
		var tangent=(spine[min(i+1,10)]-spine[max(0,i-1)]).normalized()
		var normal=axis.cross(tangent).normalized()
		axis=tangent.cross(normal)
		var ring=[]
		for j in 20:
			var a=TAU*j/20+.054*i
			var radial=axis*cos(a)*.89+normal*sin(a)
			ring.append(spine[i]+radial*widths[i]*(1.0 if j%2 else .935))
		if i>0:
			for j in 20:
				var k=(j+1)%20
				var streak=.065*sin(37*j)+.105*cos(TAU*j/20)
				var tone=fur.darkened(.21-.027*i).lightened(streak)
				if i>=9 or (i==8 and j%3==1): tone=Color(CREAM).darkened(.13-streak)
				m.quad(last[j],last[k],ring[k],ring[j],tone)
				if i<3 or i>9 or j%2!=i%2: continue
				var ridge=(ring[j]+ring[k])*.5-spine[i]
				var point=spine[i]+ridge*1.25+tangent*widths[i]*(.42+.26*cos(j*9+i))
				m.tri(last[j],last[k],point,tone.lightened(.08))
				m.tri(last[j],point,ring[j],tone)
				m.tri(last[k],ring[k],point,tone.darkened(.14))
				m.tri(ring[j],point,ring[k],tone.darkened(.24))
		last=ring

func equip(id):
	if current==id: return
	current=id
	if gun: gun.queue_free()
	var m=Carve.new()
	m.beam(Vector3(0,-.17,-.1),Vector3(0,.154,-.118),.059,.05,BELT)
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
			m.beam(Vector3(0,.01,-.426),tip,.045,.029,"94522f")
			m.beam(tip,Vector3(0,.19,-.09),.014,.011,GOLD)
		m.oval(Vector3(0,.187,-.09),Vector3.ONE*.07,"44454b")
	else:
		var length={"Pistol":.38,"Rifle":.85,"Scatter":.71,"Royal":1.05,"Tactical":.64,
			"Launcher":.51,"Precision":1.13,"Cannon":.88,"Blaster":.55}[id]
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
	gun=m.attach(arms)

func pose(dt,speed=0.0,mode="idle",turn=0.0,pitch=0.0):
	clock+=dt
	stride+=speed*dt*2.4
	var run=min(speed/5.0,1.0)
	var step=sin(stride)*run
	var wave=sin(clock*3)
	kick=move_toward(kick,0,dt*6)
	sting=move_toward(sting,0,dt*5)
	var climbing=mode=="climb"
	var low=mode in ["crouch","land","dodge"]
	body.position.y=lerp(body.position.y,abs(step)*.072+wave*.015-(.26 if low else 0.0),min(1,dt*18))
	body.rotation.x=lerp(body.rotation.x,-.21*run+sting*.29+(-.38 if low else 0.0),min(1,dt*14))
	head.rotation.x=pitch*.5-body.rotation.x*.7+.034*wave
	head.rotation.y=sin(clock*1.32)*.11*(1-run)
	lean=lerp(lean,clamp(turn,-.6,.6),min(1,dt*7))
	tail.rotation.y=lerp(tail.rotation.y,wave*.092+sin(stride-.7)*run*.16+lean*.7,min(1,dt*11))
	tail.rotation.z=.044*sin(clock*2.3)+step*.065
	body.rotation.z=lerp(body.rotation.z,step*.053+lean*.14,min(1,dt*12))
	tail.rotation.x=lerp(tail.rotation.x,.07*wave+run*.42+(.47 if mode=="air" else 0.0),min(1,dt*9))
	for i in 2:
		ears[i].rotation.x=.11*sin(clock*5+i)+step*.18
		feet[i].rotation.x=lerp(feet[i].rotation.x,step*(1 if i else -1)*.95 if mode!="air" else .6-i,min(1,dt*24))
		feet[i].position.y=lerp(feet[i].position.y,(.31 if low else .46)+max(0,sin(stride+i*PI))*run*.16,min(1,dt*24))
	gun.visible=not climbing
	var angle=pitch+.05 if mode=="aim" else -.24
	if climbing: angle=.95+step*.43
	if mode in ["heal","reload"]: angle=.65+.3*sin(clock*11)
	if mode=="strike": angle=-1.0
	arms.rotation.x=lerp(arms.rotation.x,angle+kick*.39,min(1,dt*18))
	arms.rotation.y=lerp(arms.rotation.y,.65 if mode=="heal" else step*.068,min(1,dt*14))
	arms.rotation.z=lerp(arms.rotation.z,-.65 if mode=="reload" else -.035*step,min(1,dt*15))
	arms.position.z=-.35+kick*.104
	if mode=="dead": rotation.z=move_toward(rotation.z,1.52,dt*4)
	if mode=="lift": arms.rotation.x=1.36
