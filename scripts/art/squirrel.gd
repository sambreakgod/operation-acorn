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
var pivot=Node3D.new()
var legs=preload("res://scripts/art/footwork.gd").new()
var paws=preload("res://scripts/art/paws.gd").new()
var travel=Vector3.ZERO
var ground_up=Vector3.UP
var phase=0.
var centre_offset=Vector3.ZERO
var stance_angles=Vector3.ZERO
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
	add_child(pivot)
	pivot.add_child(body)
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
	legs.build(self)
	tail=Hero.piece(body,["tail",fur,tip,pattern],brush,Vector3(0,.39,.13))
	if not brush_mat:
		brush_mat=ShaderMaterial.new()
		brush_mat.shader=preload("res://assets/brush.gdshader")
	tail.material_override=brush_mat
	tail.scale=Vector3(1.03,.99,.96)
	arms=Node3D.new()
	body.add_child(arms)
	arms.position=Vector3(.25,.926,-.35)
	paws.build(self)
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
		relaxed=Hero.piece(body,["relaxed",paw_fur],Hero.relaxed_arms.bind(paw_fur))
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
	paws.cartridge.hide()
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

# Keep the spin on a visual pivot below the scout. The collision capsule,
# weapon trajectory, camera and actual direction of travel are independent.
func roll_pose(mode):
	if mode!="roll":
		pivot.transform=Transform3D.IDENTITY
		return
	var dir=travel.slide(Vector3.UP).normalized()
	if dir.is_zero_approx(): dir=Vector3.FORWARD
	var theta=TAU*phase-.72*sin(TAU*phase)
	var spin=Basis(Vector3.UP.cross(dir),theta)
	var centre=Vector3(0,.72,-.08*legs.fold)
	var offset=centre-spin*centre
	# Keep the tucked head, ears and pack above the ground through the
	# inversion. These landmarks are in pose space and need no scene queries.
	var frame=Transform3D(spin,offset)*body.transform
	var skull=frame*head.transform
	var floor_y=minf(skull.origin.y-.58,(frame*Vector3(0,.94,.65)).y-.14)
	for i in 2:
		var ear=skull*ears[i].transform
		floor_y=minf(floor_y,(ear*Vector3(.13*(i*2-1),.344,.02)).y-.051)
	offset.y-=minf(0.,floor_y)
	pivot.transform=Transform3D(spin,offset)

func pose(dt,speed=0.0,mode="idle",turn=0.0,pitch=0.0):
	clock+=dt
	action=mode
	face.pose(dt,clock,mode,sting)
	bound=lerpf(bound,float(mode=="sprint"),1.-exp(-12.*dt))
	sneak=lerpf(sneak,float(sneaking),1.-exp(-11.*dt))
	lean=lerpf(lean,clampf(turn,-.6,.6),1.-exp(-10.*dt))
	legs.advance(self,dt,speed,mode)
	var climbing=mode in ["climb","pull","swing"]
	var step=sin(stride)*(1. if mode=="climb" else legs.weight)
	var wave=sin(clock*3)
	if flare:
		var age=(1.-kick)*recoil_duration
		flare.visible=kick>0. and age<.06
		if flare.visible: flare.scale=Vector3.ONE*(1.-age*6.)
	var recoil=recoil_pose
	kick=move_toward(kick,0,dt/recoil_duration)
	sting=move_toward(sting,0,dt*5)

	# Rise between foot strikes and settle as the supporting knee takes weight.
	var blend=1.-exp(-21.*dt)
	var landing=sin(PI*sqrt(phase)) if mode=="land" else 0.
	var heave=sin(PI*phase) if mode=="pull" else 0.
	var bounce=(.5-.5*cos(2.*stride))*(.064+.053*bound-.03*sneak)
	var run=legs.weight
	var offset=Vector3(-.035*cos(stride)*run,wave*.014*(1.-run)+bounce*run-.205*legs.crouch,0)
	var tilt=-.18*run-.18*bound-.315*legs.crouch+.29*sting
	var bank=step*.067+lean*.15
	var twist=-step*.12
	if mode=="air":
		tilt=-.13-.16*legs.flight
		bank+=clampf(travel.x*.035,-.19,.19)
	elif mode=="climb":
		offset=Vector3(.079*step,.036*cos(stride*2),.165)
		tilt=-.18
		bank=-.135*step
		twist=.13*cos(stride)
	elif mode=="pull":
		offset=Vector3(.067*heave,-.15*heave,.165*(1.-phase))
		tilt=-.21-.64*heave
		bank=-.24*heave
	elif mode=="vault":
		tilt=-.92
		bank=-.78
	elif mode=="slide": tilt=.41
	elif mode=="kick": tilt=.43
	elif mode=="swing": tilt=.45
	elif mode=="dive": tilt=-.08
	elif mode=="roll": tilt=0.
	# Turn around the hips instead of sweeping the legs through the floor.
	var hip=Vector3(0,.46,0)
	centre_offset=centre_offset.lerp(offset,blend)
	stance_angles=stance_angles.lerp(Vector3(tilt,twist,bank),blend)
	body.rotation=stance_angles+Vector3(-.87*legs.fold-.33*landing,0,.17*legs.fold)
	body.position=hip-body.basis*hip+centre_offset+Vector3(0,-.177*legs.fold-.178*landing,.265*legs.fold)
	legs.pose(self,mode,dt)

	var reload_arc=sin(progress*PI) if mode=="reload" else 0.
	var gaze=pitch*.5-body.rotation.x*.67+.031*wave-.225*reload_arc
	if climbing: gaze=.41-.53*heave
	if mode=="air": gaze+=legs.flight*.15
	head.rotation.x=lerpf(head.rotation.x,gaze-1.1*legs.fold,1.-exp(-25.*dt))
	head.rotation.y=lerpf(head.rotation.y,sin(clock*1.32)*.105*(1.-run)+lean*.29-twist*.65,blend)
	head.rotation.z=-body.rotation.z*.59
	# Let the brush follow the hips a beat later. It curls in for the roll.
	var trail=.065*wave+run*.33+bound*(.17+.086*cos(stride*2))+.49*legs.air+sneak*.46
	var swish=wave*.093+sneak*.42+sin(stride-.72)*run*.19+lean*.7
	tail.rotation.y=lerpf(tail.rotation.y,swish,1.-exp(-11.*dt))
	tail.rotation.z=.058*sin(clock*2.3)+step*.084+lean*.18
	tail.rotation.x=lerpf(tail.rotation.x,trail,1.-exp(-10.*dt))
	tail.scale=Vector3(1.03,.99,.96).lerp(Vector3(.51,.44,.4),legs.fold)
	tail.position.z=.13-.17*legs.fold
	for i in 2:
		var flick=pow(maxf(0,cos(clock*3.7+i*2.6)),16)
		ears[i].rotation.x=.095*sin(clock*5+i)+step*.18-.23*face.focus-.28*sting+.29*flick+1.12*legs.fold-.24*landing
		ears[i].rotation.z=(i*2-1)*(.115*face.surprise-.12*flick)
	roll_pose(mode)
	if is_instance_valid(spare): spare.visible=not stowed and mode!="roll"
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
	if mode=="dive": angle=1.4
	if mode=="throw": angle=1.62
	if axe.visible and mode not in ["heal","lift"]: angle=.85
	if not gun.visible or mode=="reload": recoil=0.
	arms.rotation.x=lerp(arms.rotation.x,angle+recoil*.46,min(1,dt*18))
	arms.rotation.y=lerp(arms.rotation.y,.65 if mode in ["heal","plating"] else step*.068,min(1,dt*14))
	arms.rotation.z=lerp(arms.rotation.z,(-.53 if climbing else -.035)*step,min(1,dt*15))
	arms.position.z=-.35+recoil*.128
	if axe.visible:
		arms.rotation.y=lerpf(arms.rotation.y,-.81,minf(1,dt*28))
		arms.rotation.z=lerpf(arms.rotation.z,.65,minf(1,dt*18))
		if mode=="strike":
			var chop=smoothstep(.17,.57,swing)
			arms.rotation=Vector3(1.33-2.02*chop,-.87+1.11*chop,.66-.86*chop)
			arms.position.z-=.16*sin(PI*swing)
	if mode=="dead": rotation.z=move_toward(rotation.z,1.52,dt*4)
	if mode=="lift": arms.rotation.x=1.36
	paws.pose(self,dt,mode,step,angle,recoil)
