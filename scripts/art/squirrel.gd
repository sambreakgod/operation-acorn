extends Node3D
const COATS={"Red":"fa5910","Grey":"a3a9bc","Black":"393453","Flying":"c68945","Fox":"e4401e"}
const CREAM="fff0ca"
const INK="2d1414"
const GOLD="ffd324"
const BELT="6a3530"
const Wardrobe=preload("res://data/wardrobe.gd")
const Kit=preload("res://scripts/art/kit.gd")
var equipment={}
var bark_rows=[]
var belt_nuts=[]
var spare
var spare_id=""
var pattern="Plain"
var body=Node3D.new()
var veteran=false
var head
var face=preload("res://scripts/art/expression.gd").new()
var ears=[]
var feet=[]
var tail
var arms
var gun
var flare
var axe
var axe_ready=false
var progress=0.0
var sneaking=false
var sneak=0.0
var swing=0.0
var clock=0.0
var stride=0.0
var bound=0.0
var kick=0.0
var sting=0.0
var action=""
var lean=0.0
var fur
var current=""

func build(species,weapon,style=Wardrobe.DEFAULT):
	veteran=style.Outfit=="Veteran"
	var colors=Wardrobe.SETS[style.Outfit]
	var canvas=colors[0]
	pattern=style.Pattern
	fur=Color(COATS[species] if style.Coat=="Natural" else Wardrobe.COATS[style.Coat])
	add_child(body)
	var m=Carve.new()
	m.oval(Vector3(0,0.7,0),Vector3(.33,.465,.29),fur)
	m.oval(Vector3(0,.7,-.15),Vector3(.27,.39,.2),CREAM)
	m.beam(Vector3(0,.51,0),Vector3(0,.63,0),.34,.35,BELT,14)
	m.block(Vector3(0,.57,-.339),Vector3(.15,.1,.035),GOLD)
	m.block(Vector3(0,.82,.32),Vector3(.59,.64,.32),canvas)
	m.block(Vector3(0,.76,.48),Vector3(.46,.34,.14),"94502e")
	# Stitch the backpack flap in the selected uniform trim.
	for s in [-1,1]:
		for j in 5:
			m.block(Vector3(s*.204,.641+j*.057,.559),Vector3(.013,.034,.014),colors[1])
		m.beam(Vector3(s*.27,1.07,.29),Vector3(s*.44,.94,.19),.077,.01,colors[2],6)
	m.block(Vector3(0,.85,.55),Vector3(.5,.105,.055),BELT)
	m.beam(Vector3(-.37,1.11,.37),Vector3(.37,1.11,.37),.12,.12,"86ab2c",12)
	for i in [-1,1]:
		m.beam(Vector3(.19*i,1.1,-.19),Vector3(.2*i,.56,-.28),.052,.045,BELT)
		m.beam(Vector3(.23*i,1.1,.37),Vector3(.3*i,1.1,.37),.13,.13,BELT,12)
		m.block(Vector3(i*.14,.821,.58),Vector3(.072,.09,.024),GOLD)
		m.block(Vector3(i*.297,.6,-.14),Vector3(.13,.19,.18),canvas)
		# Quilted shoulder pads, radio harness and compression straps.
		m.oval(Vector3(.305*i,.95,-.038),Vector3(.143,.174,.196),canvas)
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
	m.beam(Vector3(0,.99,0),Vector3(0,1.13,0),.35,.32,colors[2],14)
	m.beam(Vector3(-.24,1,-.2),Vector3(-.25,.73,-.32),.116,.02,colors[2])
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
		for j in 3:
			var cheek=Vector3(.329*i,-.032-.065*j,-.185)
			m.beam(cheek,cheek+Vector3((.16-.015*j)*i,.054-j*.041,.048),.075,.002,fur.lightened(.21-.05*j),5)
		m.oval(Vector3(i*.105,-.11,-.317),Vector3(.18,.132,.16),CREAM,12)
		m.oval(Vector3(i*.314,-.112,-.322),Vector3(.069,.031,.016),"ff9860",8,4)
		# Cinnamon cheek tufts and a curved smile above the incisors.
		for j in 6:
			var base=Vector3(i*(.297+j*.012),-.135+j*.032,-.284+j*.005)
			m.beam(base,base+Vector3(i*(.105+.036*sin(j)),.03+j*.008,.024),.034,.003,fur.lightened(.28-.036*j),5)
		m.beam(Vector3(0,-.178,-.453),Vector3(.053*i,-.19,-.441),.009,.009,BELT,5)
		m.beam(Vector3(.053*i,-.19,-.441),Vector3(.112*i,-.16,-.469),.009,.003,BELT,5)
		m.block(Vector3(i*.024,-.223,-.414),Vector3(.044,.074,.042),"fffae6")
	m.oval(Vector3(0,-.054,-.469),Vector3(.088,.056,.053),INK)
	m.oval(Vector3(-.026,-.035,-.517),Vector3(.022,.009,.006),"b78378",7,4)
	# Field cap, stitched band and brass rank insignia.
	# Keep the fur visible above a headband and brass aviator goggles.
	m.beam(Vector3(0,.208,0),Vector3(0,.292,0),.425,.381,canvas,22)
	m.beam(Vector3(0,.288,0),Vector3(0,.303,0),.384,.367,colors[1],22)
	if not veteran:
		m.beam(Vector3(-.2,.32,-.27),Vector3(.2,.32,-.27),.044,.044,BELT)
		for side in [-1,1]:
			var lens=Vector3(side*.155,.321,-.268)
			m.oval(lens,Vector3(.164,.136,.095),BELT,14,8)
			m.oval(lens+Vector3.FORWARD*.04,Vector3(.151,.121,.08),GOLD,14,8)
			m.oval(lens+Vector3.FORWARD*.072,Vector3(.125,.099,.063),"0c404b",14,8)
			m.oval(lens+Vector3(-.019,.029,-.124),Vector3(.062,.026,.012),"89edff",9,5,.34)
			m.oval(lens+Vector3(-.056,.044,-.117),Vector3.ONE*.017,"fffbea",7,4)
	for i in [-1,1]:
		m.oval(Vector3(.412*i,.039,.034),Vector3(.078,.143,.141),"242e2a")
		m.oval(Vector3(.462*i,.039,.034),Vector3(.05,.107,.109),colors[1])
		m.beam(Vector3(.454*i,.032,.03),Vector3(.38*i,.281,.062),.024,.022,BELT)
	m.beam(Vector3(.456,.03,-.044),Vector3(.217,-.14,-.484),.016,.013,INK)
	m.oval(Vector3(.217,-.14,-.484),Vector3(.058,.032,.034),INK)
	Kit.paint(m,pattern)
	head=m.attach(body,Vector3(0,1.395,-.058))
	face.build(head)
	if veteran: beret()
	for i in [-1,1]:
		var ear=Carve.new()
		ear.oval(Vector3.ZERO,Vector3(.117,.23,.092),fur,10,6,.22*i)
		ear.oval(Vector3(0,.01,-.043),Vector3(.081,.17,.063),"f69868",10,6,.22*i)
		for j in 4:
			var tuft=Vector3((.052*j-.048)*i,.133,-.012)
			ear.beam(tuft,tuft+Vector3(.058*i,.152+.054*sin(j*1.55),.024),.042,.003,fur.darkened(.17+j*.044),5)
		ears.append(ear.attach(head,Vector3(.333*i,.393,.053)))
	m=Carve.new()
	brush(m)
	tail=m.attach(body,Vector3(0,.39,.13))
	var brush_mat=ShaderMaterial.new()
	brush_mat.shader=preload("res://assets/brush.gdshader")
	tail.material_override=brush_mat
	tail.scale=Vector3(1.03,.99,.96)
	arms=Node3D.new()
	body.add_child(arms)
	arms.position=Vector3(.25,.926,-.35)
	m=Carve.new()
	for i in [-1,1]:
		var palm=Vector3(.02,-.032,-.1 if i==1 else -.435)
		m.beam(Vector3(.27*i-.25,.047,.33),palm,.109,.075,fur)
		m.oval(palm,Vector3(.088,.11,.089),BELT)
	m.attach(arms)
	axe=preload("res://scripts/art/hatchet.gd").build().attach(arms)
	axe.visible=false
	equipment=Kit.build(self,colors)
	equip(weapon)

# Build the raid accessories only for the equipped scout.
func build_field_kit():
	var gear_art=preload("res://scripts/art/forest_gear.gd")
	bark_rows=gear_art.wear(self)
	var nut=gear_art.grenade().bake()
	for i in 2:
		var node=MeshInstance3D.new()
		node.mesh=nut
		body.add_child(node)
		node.position=Vector3(-.39,.56,.14+i*.26)
		node.scale=Vector3.ONE*.61
		node.hide()
		belt_nuts.append(node)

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
				if pattern=="Bandit" and i in [4,6,8]: tone=Color("392944").lightened(streak)
				if pattern=="Blaze" and j%10<3: tone=Color(CREAM).darkened(.13-streak)
				if pattern=="Freckles" and (i*3+j)%7==0: tone=Color("ffcb60")
				m.quad(last[j],last[k],ring[k],ring[j],tone)
				# Unwrap the final column past the seam to avoid a stretched stripe.
				var origin=Vector2(j,i)
				m.uv.append_array(PackedVector2Array([origin+Vector2.UP,origin+Vector2(1,-1),origin+Vector2.RIGHT,origin+Vector2.UP,origin+Vector2.RIGHT,origin]))
				if i<3 or i>9: continue
				# Layered short locks follow the curve and overlap the next ring.
				var ridge=(ring[j]+ring[k])*.5-spine[i]
				var center=spine[i]+ridge*1.105
				var flow=tangent*widths[i]*(.35+.18*sin(i*11+j*5))
				var tip=center+flow+ridge*.045
				var edge=(ring[k]-ring[j])*.57
				var root=(last[j]+last[k])*.5
				var crown=center+ridge*.075
				m.tri(root,center-edge,crown,tone.lightened(.065))
				m.tri(root,crown,center+edge,tone.darkened(.03))
				m.tri(center-edge,tip,crown,tone.lightened(.125))
				m.tri(crown,tip,center+edge,tone)
				m.tri(crown-edge*.102,crown+edge*.102,tip+ridge*.02,tone.lightened(.24))
				var mid=origin+Vector2(.5,0)
				var a=mid+Vector2.UP
				var b=mid+Vector2.DOWN*.6
				m.uv.append_array(PackedVector2Array([a,origin,mid,a,mid,origin+Vector2.RIGHT,origin,b,mid,mid,b,origin+Vector2.RIGHT,mid-Vector2(.05,0),mid+Vector2(.05,0),b]))

		last=ring

var parts={}
func field_kit(bark,acorns):
	if bark_rows.is_empty(): build_field_kit()
	for i in bark_rows.size(): bark_rows[i].visible=bark>i*Catalog.PLATE_HP
	for i in belt_nuts.size(): belt_nuts[i].visible=acorns>i

func equip(id,gear={}):
	for key in equipment: equipment[key].visible=gear.has(key)
	var next=""
	for item in gear:
		if item in Catalog.GUNS and item!=id and item!="Sling":
			next=item
			break
	if spare_id!=next:
		if is_instance_valid(spare): spare.queue_free()
		spare_id=next
		if next:
			spare=preload("res://scripts/art/weapon.gd").build(next,{}).attach(body,Vector3(.28,.42,.59))
			spare.rotation=Vector3(1.57,0,-.21)
			spare.scale=Vector3.ONE*.79
	var fitted={}
	for part in Catalog.PARTS:
		if gear.has(part): fitted[part]=true
	if current==id and parts==fitted: return
	parts=fitted
	current=id
	if gun: gun.queue_free()
	gun=preload("res://scripts/art/weapon.gd").build(id,parts).attach(arms)
	if veteran:
		var gold=StandardMaterial3D.new()
		gold.albedo_color=Color("ffbc27")
		gold.metallic=.32
		gold.roughness=.28
		gun.material_override=gold
	flare=preload("res://scripts/art/weapon.gd").flare(gun,id)

func beret():
	var hat=Carve.new()
	hat.oval(Vector3(0,.39,0),Vector3(.48,.075,.41),"36251c")
	hat.oval(Vector3(.06,.46,0),Vector3(.51,.14,.43),"942333",14,6,.14)
	hat.oval(Vector3(-.14,.46,-.399),Vector3(.075,.085,.03),"ffd358")
	hat.attach(head)

func pose(dt,speed=0.0,mode="idle",turn=0.0,pitch=0.0):
	clock+=dt
	face.pose(dt,clock,mode,sting)
	bound=lerpf(bound,float(mode=="sprint"),1-exp(-12*dt))
	sneak=lerpf(sneak,float(sneaking),1-exp(-11*dt))
	stride+=speed*dt*(2.4-.48*bound+.52*sneak)
	var run=min(speed/5.0,1.0)
	var step=sin(stride)*run
	var wave=sin(clock*3)
	if flare:
		flare.visible=kick>.62
		if flare.visible: flare.scale=Vector3.ONE*kick
	kick=move_toward(kick,0,dt*6)
	sting=move_toward(sting,0,dt*5)
	var climbing=mode in ["climb","pull","swing"]
	var low=sneaking or mode in ["crouch","land","dodge","vault","slide","roll"]
	body.position.y=lerp(body.position.y,abs(step)*(.072+.06*bound-.052*sneak)+wave*.015-(.26 if low else 0.0),min(1,dt*18))
	body.rotation.x=lerp(body.rotation.x,-.21*run-.16*bound+sting*.29+(-.38 if low else 0.0),min(1,dt*14))
	head.rotation.x=pitch*.5-body.rotation.x*.7+.034*wave
	head.rotation.y=sin(clock*1.32)*.11*(1-run)
	lean=lerp(lean,clamp(turn,-.6,.6),min(1,dt*7))
	if climbing:
		body.rotation.x=lerp(body.rotation.x,-.52 if mode=="pull" else -.19,minf(1,dt*21))
		body.position.z=lerp(body.position.z,.16,minf(1,dt*14))
		head.rotation.x=lerpf(head.rotation.x,.41,minf(dt*21,1))
		body.rotation.z=lerpf(body.rotation.z,step*.18,minf(dt*14,1))
	else: body.position.z=lerp(body.position.z,0.0,minf(1,dt*14))
	if mode=="vault":
		body.rotation.z=lerp(body.rotation.z,-.77,min(1,dt*21))
		body.rotation.x=lerp(body.rotation.x,-.94,min(1,dt*16))
	if mode=="slide": body.rotation.x=lerpf(body.rotation.x,.45,minf(dt*19,1))
	if mode=="kick": body.rotation.x=lerp(body.rotation.x,.6,min(1,dt*20))
	tail.rotation.y=lerp(tail.rotation.y,wave*.092+sneak*.43+sin(stride-.7)*run*.16+lean*.7,min(1,dt*11))
	tail.rotation.z=.058*sin(clock*2.3)+step*.084+lean*.18
	body.rotation.z=lerp(body.rotation.z,step*.053+lean*.14,min(1,dt*12))
	tail.rotation.x=lerp(tail.rotation.x,.07*wave+run*.42+bound*(.19+.1*cos(stride*2))+(.47 if mode=="air" else .0)+sneak*.61,min(1,dt*9))
	for i in 2:
		var flick=pow(maxf(0,cos(clock*3.7+i*2.6)),16)
		ears[i].rotation.x=.095*sin(clock*5+i)+step*.18-.23*face.focus-.28*sting+.29*flick
		ears[i].rotation.z=(i*2-1)*(.115*face.surprise-.12*flick)
		feet[i].rotation.x=lerp(feet[i].rotation.x,step*(1 if i else -1)*(.95+.23*bound) if mode!="air" else .6-i,min(1,dt*24))
		feet[i].position.y=lerp(feet[i].position.y,(.31 if low else .46)+max(0,sin(stride+i*PI))*run*.16,min(1,dt*24))
		if mode in ["kick","vault"]:
			feet[i].rotation.x=lerp(feet[i].rotation.x,-1.0 if i else 1.18,min(1,dt*38))
		if mode in ["roll","slide"]:
			feet[i].rotation.x=lerpf(feet[i].rotation.x,1.4,minf(dt*30,1))
	var show_weapon=not climbing and mode not in ["vault","roll","dive","throw"]
	axe.visible=show_weapon and (axe_ready or mode=="strike")
	gun.visible=show_weapon and not axe.visible
	var angle=pitch+.05 if mode=="aim" else -.24
	if climbing: angle=1.37 if mode=="pull" else 1.14+step*.33
	if mode=="swing":
		angle=1.74
		body.rotation.x=lerpf(body.rotation.x,.53,1-exp(-18*dt))
	if mode=="wallrun": angle=.38
	if mode in ["heal","plating"]: angle=.65+.3*sin(clock*11)
	var reload_arc=sin(progress*PI) if mode=="reload" else 0.0
	if mode=="reload":
		angle=.04+.81*reload_arc-.28*sin(progress*TAU)
		head.rotation.x-=reload_arc*.24
	if mode=="dive": angle=1.4
	if mode=="throw": angle=1.62
	if axe.visible and mode not in ["heal","lift"]: angle=.85
	arms.rotation.x=lerp(arms.rotation.x,angle+kick*.39,min(1,dt*18))
	arms.rotation.y=lerp(arms.rotation.y,.65 if mode in ["heal","plating"] else step*.068,min(1,dt*14))
	arms.rotation.z=lerp(arms.rotation.z,-.92*reload_arc if mode=="reload" else (-.53 if climbing else -.035)*step,min(1,dt*15))
	arms.position.z=-.35+kick*.104+.18*reload_arc
	if axe.visible:
		arms.rotation.y=lerpf(arms.rotation.y,-.81,minf(1,dt*28))
		arms.rotation.z=lerpf(arms.rotation.z,.65,minf(1,dt*18))
		if mode=="strike":
			var chop=smoothstep(.17,.57,swing)
			arms.rotation=Vector3(1.33-2.02*chop,-.87+1.11*chop,.66-.86*chop)
			arms.position.z-=.16*sin(PI*swing)
	if mode=="dead": rotation.z=move_toward(rotation.z,1.52,dt*4)
	if mode=="lift": arms.rotation.x=1.36
