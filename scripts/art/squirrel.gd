extends Node3D
const Hero=preload("res://scripts/art/hero.gd")
const COATS={"Red":"fa6214","Grey":"9799a3","Black":"332c45","Flying":"c76e2e","Fox":"c64414"}
const CREAM="fff0ca"
# Natural Pathfinder colours. Reward outfits still use the player's unlocked
# uniform and are validated independently by Wardrobe.
const UNIFORMS={
	"Red":["067a77","ffbb39","ed2f16"],
	"Grey":["486531","b5dc43","ffb527"],
	"Black":["34205e","a66dff","12d2df"],
	"Flying":["c64c1a","ffb428","207ceb"],
	"Fox":["4d5731","f2ae31","cf2a21"]}
const TIPS={"Red":"ffe8b7","Grey":"faf6ec","Black":"7861ab","Flying":"ffdc9c","Fox":"482222"}
const Wardrobe=preload("res://data/wardrobe.gd")
const Weapon=preload("res://scripts/art/weapon.gd")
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
var recoil_power=0.0
var recoil_duration=.16
# The muzzle jumps immediately, reaches full travel on the following frames
# and eases home before the next shot. This moves the rig, never the aim ray.
var recoil_pose:float:
	get:
		if kick<=0.: return 0.
		var phase=1.-kick
		var rise=.6+.4*smoothstep(0.,.2,phase)
		return recoil_power*rise*(1.-smoothstep(.2,.94,phase))
var sting=0.0
var action=""
var lean=0.0
var fur
var current=""

var costume
var backpack
var membrane
var spread=0.0
var relaxed
var paw_fur:Color
var tip:Color
var uniform
var stowed=false
static var brush_mat:ShaderMaterial
static var axe_mesh:ArrayMesh

func build(species,weapon,style=Wardrobe.DEFAULT,custom=false):
	veteran=style.Outfit=="Veteran"
	uniform=UNIFORMS[species] if style.Outfit=="Pathfinder" and not custom else Wardrobe.SETS[style.Outfit]
	pattern=style.Pattern
	fur=Color(COATS[species] if style.Coat=="Natural" else Wardrobe.COATS[style.Coat])
	paw_fur=Color(fur,.23)
	tip=Color(TIPS[species])
	add_child(body)
	Hero.piece(body,["vest",paw_fur,uniform,custom,species=="Flying"],Hero.waistcoat.bind(paw_fur,uniform,custom,species=="Flying"))
	if not custom:
		backpack=Hero.piece(body,["pack",species,uniform],Hero.pack.bind(species,uniform))
	if species=="Flying":
		membrane=Hero.piece(body,["patagium",paw_fur],Hero.patagium.bind(paw_fur))
		membrane.hide()
	head=Hero.piece(body,["head",paw_fur,pattern],draw_head,Vector3(0,1.395,-.058))
	face.build(head)
	if not custom:
		var hat="Fox" if veteran else species
		set_costume(Hero.piece(head,["hat",hat,paw_fur,uniform],Hero.headpiece.bind(hat,paw_fur,uniform)))
	for i in [-1,1]:
		ears.append(Hero.piece(head,["ear",paw_fur,i],Hero.ear.bind(paw_fur,i),Vector3(.333*i,.393,.053)))
		feet.append(Hero.piece(self,["foot",paw_fur,i],Hero.foot.bind(paw_fur,i),Vector3(i*.18,.46,0)))
	tail=Hero.piece(body,["tail",fur,tip,pattern],brush,Vector3(0,.39,.13))
	if not brush_mat:
		brush_mat=ShaderMaterial.new()
		brush_mat.shader=preload("res://assets/brush.gdshader")
	tail.material_override=brush_mat
	tail.scale=Vector3(1.03,.99,.96)
	arms=Node3D.new()
	body.add_child(arms)
	arms.position=Vector3(.25,.926,-.35)
	Hero.piece(arms,["arms",paw_fur],Hero.arms.bind(paw_fur,false))
	if not axe_mesh: axe_mesh=preload("res://scripts/art/hatchet.gd").build().bake()
	axe=MeshInstance3D.new()
	axe.mesh=axe_mesh
	arms.add_child(axe)
	axe.visible=false
	equipment=Kit.build(self,uniform)
	equip(weapon)

func glide(open,dt):
	if not membrane: return
	spread=move_toward(spread,float(open),dt*6.5)
	membrane.visible=spread>.01
	membrane.scale.x=lerpf(.54,1.,smoothstep(0.,1.,spread))

func draw_head(m):
	Hero.head(m,paw_fur)
	Kit.paint(m,pattern)

func set_costume(node):
	if costume and costume!=node: costume.hide()
	costume=node
	if costume: costume.visible=not equipment.has("Helmet") or not equipment.Helmet.visible

func stow_weapon(value):
	stowed=value
	arms.visible=not value
	if value and not relaxed:
		relaxed=Hero.piece(body,["relaxed",paw_fur],Hero.arms.bind(paw_fur,true))
	if relaxed: relaxed.visible=value
	if is_instance_valid(spare): spare.visible=not value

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
		Vector3(-.46,.37,1.01),Vector3(-.59,.69,1.13),Vector3(-.68,1.04,1.18),
		Vector3(-.73,1.34,1.12),Vector3(-.77,1.60,.87),Vector3(-.798,1.67,.563),
		Vector3(-.80,1.50,.296),Vector3(-.80,1.245,.338),Vector3(-.80,1.237,.59)]
	var widths=[.092,.137,.217,.324,.386,.419,.414,.388,.329,.261,.159,.006]
	var last=[]
	var axis=Vector3.RIGHT
	for i in spine.size():
		var tangent=(spine[min(i+1,spine.size()-1)]-spine[max(0,i-1)]).normalized()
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
				if i>=9 or (i==8 and j%3==1): tone=tip.darkened(.08-streak)
				if pattern=="Bandit" and i in [4,6,8]: tone=Color("392944").lightened(streak)
				if pattern=="Blaze" and j%10<3: tone=Color(CREAM).darkened(.13-streak)
				if pattern=="Freckles" and (i*3+j)%7==0: tone=Color("ffcb60")
				m.quad(last[j],last[k],ring[k],ring[j],tone)
				# Unwrap the final column past the seam to avoid a stretched stripe.
				var origin=Vector2(j,i)
				m.uv.append_array(PackedVector2Array([origin+Vector2.UP,origin+Vector2(1,-1),origin+Vector2.RIGHT,origin+Vector2.UP,origin+Vector2.RIGHT,origin]))
				if i<3 or i>10: continue
				# Layered short locks follow the curve and overlap the next ring.
				var ridge=(ring[j]+ring[k])*.5-spine[i]
				var center=spine[i]+ridge*1.076
				var flow=tangent*widths[i]*(.24+.112*sin(i*11+j*5))
				var end=center+flow+ridge*.045
				var edge=(ring[k]-ring[j])*.57
				var root=(last[j]+last[k])*.5
				var crown=center+ridge*.061
				var first=m.normals.size()
				m.tri(root,center-edge,crown,tone.lightened(.065))
				m.tri(root,crown,center+edge,tone.darkened(.03))
				m.tri(center-edge,end,crown,tone.lightened(.125))
				m.tri(crown,end,center+edge,tone)
				m.tri(crown-edge*.102,crown+edge*.102,end+ridge*.02,tone.lightened(.24))
				# Blend the lock facets outwards along the brush. Both sides of
				# an overlapping lock should pick up the same rim light.
				var outward=ridge.normalized()
				for n in range(first,m.normals.size()):
					var facet=m.normals[n]
					m.normals[n]=(outward+facet*signf(facet.dot(outward))*.32).normalized()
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
	if costume: costume.visible=not equipment.Helmet.visible
	if backpack: backpack.visible=not equipment.Pack.visible
	var next=""
	for item in gear:
		if item in Catalog.GUNS and item!=id and item!="Sling":
			next=item
			break
	if spare_id!=next:
		if is_instance_valid(spare): spare.queue_free()
		spare_id=next
		if next:
			spare=Weapon.mount(body,next,{})
			spare.visible=not stowed
			spare.position=Vector3(.28,.42,.59)
			spare.rotation=Vector3(1.57,0,-.21)
			spare.scale=Vector3.ONE*.79
	var fitted={}
	for part in Catalog.PARTS:
		if gear.has(part): fitted[part]=true
	if current==id and parts==fitted: return
	parts=fitted
	current=id
	# Remote scouts and the practice range only send a fire pulse. Give them
	# the stock response, and never carry an old kick into a new weapon.
	kick=0.
	var stats=Catalog.GUNS[id]
	recoil_duration=minf(stats.delay,.115+.049*stats.kick)
	recoil_power=visual_kick(stats.kick)
	if gun: gun.queue_free()
	gun=Weapon.mount(arms,id,parts)
	if veteran:
		var gold=StandardMaterial3D.new()
		gold.albedo_color=Color("ffbc27")
		gold.metallic=.32
		gold.roughness=.28
		gun.material_override=gold
	flare=Weapon.flare(gun,id)

func visual_kick(degrees):
	# Keep light weapons readable on a small screen. Cap travel at the
	# cannon's kick so an extended burst never clips the sight geometry.
	return .24+.76*sqrt(clampf(degrees/Catalog.GUNS.Cannon.kick,0.,1.))

func fire_pulse(impulse,shake):
	# Use the actual shot after grip, mastery, bracing and focus modifiers.
	recoil_power=visual_kick(rad_to_deg(impulse))*(.55 if not shake else 1.)
	kick=1.

func beret():
	set_costume(Hero.piece(head,["hat","Fox",paw_fur,uniform],Hero.headpiece.bind("Fox",paw_fur,uniform)))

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
		var age=(1.-kick)*recoil_duration
		flare.visible=kick>0. and age<.06
		if flare.visible: flare.scale=Vector3.ONE*(1.-age*6.)
	var travel=recoil_pose
	kick=move_toward(kick,0,dt/recoil_duration)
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
	if not gun.visible or mode=="reload": travel=0.
	arms.rotation.x=lerp(arms.rotation.x,angle+travel*.46,min(1,dt*18))
	arms.rotation.y=lerp(arms.rotation.y,.65 if mode in ["heal","plating"] else step*.068,min(1,dt*14))
	arms.rotation.z=lerp(arms.rotation.z,-.92*reload_arc if mode=="reload" else (-.53 if climbing else -.035)*step,min(1,dt*15))
	arms.position.z=-.35+travel*.128+.18*reload_arc
	if axe.visible:
		arms.rotation.y=lerpf(arms.rotation.y,-.81,minf(1,dt*28))
		arms.rotation.z=lerpf(arms.rotation.z,.65,minf(1,dt*18))
		if mode=="strike":
			var chop=smoothstep(.17,.57,swing)
			arms.rotation=Vector3(1.33-2.02*chop,-.87+1.11*chop,.66-.86*chop)
			arms.position.z-=.16*sin(PI*swing)
	if mode=="dead": rotation.z=move_toward(rotation.z,1.52,dt*4)
	if mode=="lift": arms.rotation.x=1.36
