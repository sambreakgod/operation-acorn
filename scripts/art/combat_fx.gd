extends Node3D
# Cosmetic only. Each shape uses one draw batch, even under full-auto fire.
enum {CHIP, SPARK, SMOKE, FLAME, RING, SCAR}
const LIMITS=[48,72,36,18,4,24]
const SURFACES={
	"wood":["ffc06b","b56932","ffcd88","64301b"],
	"stone":["c7c8bc","818397","ded5c3","605a64"],
	"leaf":["d4ed51","649e26","c9ee88",""],
	"soil":["bc8447","805031","e7b870",""],
	"metal":["fff7b0","ffad30","c2d5da","484252"]
}
class Particle:
	var start:Vector3
	var speed:Vector3
	var tint:Color
	var size:Vector3
	var basis:Basis
	var age:float
	var life:float
	var gravity:float
	var spin:float
	var ray:bool
	var surface:Node3D

class Batch:
	var mesh=MultiMesh.new()
	var slots:Array[Particle]=[]
	var count=0
	var cursor=0

var batches:Array[Batch]=[]
var dice=RandomNumberGenerator.new()

func _ready():
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	for kind in LIMITS.size():
		var b=Batch.new()
		batches.append(b)
		for i in LIMITS[kind]: b.slots.append(Particle.new())
		b.mesh.transform_format=MultiMesh.TRANSFORM_3D
		b.mesh.use_colors=true
		b.mesh.mesh=shape(kind)
		b.mesh.instance_count=LIMITS[kind]
		b.mesh.visible_instance_count=0
		var layer=MultiMeshInstance3D.new()
		layer.multimesh=b.mesh
		layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(layer)

func shape(kind):
	var m=Carve.new()
	match kind:
		CHIP:
			# A splinter with a split tip, light sapwood and two dark bark facets.
			var a=Vector3(-.52,-1,-.24)
			var b=Vector3(.58,-.71,-.2)
			var c=Vector3(.29,1,0)
			var d=Vector3(-.42,.58,.17)
			var e=Vector3(.15,-.35,.53)
			m.quad(a,b,c,d,"966f58")
			m.tri(a,d,e,"caac91")
			m.tri(b,e,c,"e7dac1")
			m.tri(e,d,c,"ffffff")
			m.tri(a,e,b,"805f54")
		SPARK:
			for axis in [Vector3.RIGHT,Vector3.BACK]:
				m.tri(Vector3.DOWN,axis,Vector3.UP*.5,"ffffff")
				m.tri(Vector3.DOWN,-axis,Vector3.UP*.5,"ffe7af")
		SMOKE,FLAME:
			# Shade the underside to keep the billows readable against sky or canopy.
			m.oval(Vector3.ZERO,Vector3.ONE,"ffffff",9,6)
			for i in m.v.size():
				m.colors[i]=m.colors[i].darkened(.31*maxf(0,.42-m.v[i].y))
		RING,SCAR:
			var steps=36 if kind==RING else 12
			for i in steps:
				var a=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/steps)
				var b=a.rotated(Vector3.UP,TAU/steps)
				if kind==RING:
					m.quad(a*.976,a,b,b*.976,"ffffff")
					m.quad(a,a+Vector3.UP*.027,b+Vector3.UP*.027,b,"ffdaa2")
				else:
					m.tri(Vector3.ZERO,a*.68,b*.68,"686062")
					m.quad(a*.68,a*(1.4 if i%3==0 else .94),b*.94,b*.68,"ffffff")
	var mesh=m.bake()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	if kind==SMOKE: mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.surface_set_material(0,mat)
	return mesh

func emit(kind:int,point:Vector3,v:Vector3,size:Vector3,tint:Color,life:float,gravity=0.,spin=0.,surface=null,normal=Vector3.UP,ray=false):
	if batches.is_empty(): return
	var b=batches[kind]
	var idx=b.count
	if idx==b.slots.size():
		idx=b.cursor
		b.cursor=(idx+1)%b.slots.size()
	else:
		b.count+=1
		b.mesh.visible_instance_count=b.count
	var p=b.slots[idx]
	p.start=point
	p.speed=v
	p.age=0
	p.life=life
	p.tint=tint
	p.size=size
	p.gravity=gravity
	p.spin=spin
	p.ray=ray
	p.surface=surface
	var axis=v.normalized() if kind in [SPARK,CHIP] and not v.is_zero_approx() else normal
	p.basis=Basis(Quaternion(Vector3.UP,axis)).rotated(axis,dice.randf_range(-PI,PI))
	paint(b,idx,kind,p)

func paint(b:Batch,i:int,kind:int,p:Particle):
	var t=p.age/p.life
	var fade=1.-t
	var at=p.start+p.speed*p.age+Vector3.DOWN*(.5*p.gravity*p.age*p.age)
	var scale_factor=1.
	var color=p.tint
	var basis=p.basis
	match kind:
		SPARK:
			scale_factor=fade
			if p.ray:
				# Slow the tips near the shock front. Keep the centre bright as
				# the pointed rays fan out, then leave only the falling embers.
				at=p.start+p.speed*(1.-fade*fade)
				scale_factor=sin(PI*sqrt(t))*fade*1.4
		CHIP:
			basis=basis.rotated(basis.x,p.age*p.spin)
			scale_factor=minf(1.,fade*3.)
		SMOKE:
			scale_factor=.22+.86*sqrt(t)
			color.a*=fade*fade
		FLAME:
			scale_factor=.23*fade+sin(PI*sqrt(t))
			color=color.lerp(Color("1672cd" if color.b>color.r else "de3b18"),t*t*t)
		RING: scale_factor=.05+.95*(1.-fade*fade)
		SCAR: scale_factor=minf(1.,fade*6.)
	b.mesh.set_instance_transform(i,Transform3D(basis.scaled_local(p.size*scale_factor),at))
	b.mesh.set_instance_color(i,color)

func tick(dt:float):
	for kind in batches.size():
		var b=batches[kind]
		var i=0
		while i<b.count:
			var p=b.slots[i]
			p.age+=dt
			if p.age>=p.life or (kind==SCAR and (not is_instance_valid(p.surface) or p.surface.is_queued_for_deletion() or not p.surface.is_visible_in_tree())):
				b.count-=1
				b.slots[i]=b.slots[b.count]
				b.slots[b.count]=p
				b.mesh.visible_instance_count=b.count
				continue
			paint(b,i,kind,p)
			i+=1

func scatter():
	return Vector3(dice.randf_range(-1,1),dice.randf_range(-1,1),dice.randf_range(-1,1)).normalized()

func streak(at,v,color,length,life):
	emit(SPARK,at,v,Vector3(.13,1,.13)*length,color,life)

func burst(at,style=""):
	var color=Color(style if style!="" else "ffdb6e")
	for i in (7 if style!="" else 4):
		streak(at,scatter()*dice.randf_range(2.5,5.),color,.18,.145)

func muzzle(at,direction,weapon):
	if weapon in ["Sling","Bow",""]: return
	var pulse=weapon in ["Cannon","Blaster"]
	var tone=Color("72fcff" if pulse else ("bcfa56" if weapon=="Thorn" else "ffcf57"))
	for i in 3:
		streak(at,(direction+scatter()*.6)*dice.randf_range(2.,5.),tone,.12,.095)
	if weapon=="Thorn": return
	var smoke=Color("9be7ff" if pulse else "e5dbce",.46)
	var size=.22 if weapon in ["Launcher","Scatter","Cannon"] else .135
	for i in 2:
		var v=direction*(1.35-i*.62)+Vector3.UP*(.45+.38*i)+scatter()*.25
		emit(SMOKE,at,v,Vector3.ONE*size,smoke,.31+.1*i)

func impact(point:Vector3,normal:Vector3,collider):
	var key=collider.get_meta("surface","soil") if is_instance_valid(collider) else "soil"
	var palette=SURFACES.get(key,SURFACES.soil)
	var n=normal.normalized() if not normal.is_zero_approx() else Vector3.UP
	var at=point+n*.028
	if palette[3]!="" and collider is StaticBody3D and not collider.is_queued_for_deletion():
		emit(SCAR,point+n*.016,Vector3.ZERO,Vector3.ONE*.077,Color(palette[3]),3.5,0,0,collider,n)
	var metal=key=="metal"
	var wood=key=="wood"
	for i in (7 if metal else (5 if wood else 3)):
		var d=(n+scatter()*.93).normalized()
		var c=Color(palette[i%2])
		if metal:
			streak(at,d*dice.randf_range(4.,9.),c,.26,.19)
		else:
			var size=Vector3(.051,.11,.049) if wood else Vector3(.063,.06,.05)
			if key=="leaf": size=Vector3(.101,.09,.022)
			var v=d*dice.randf_range(1.7,4.8)+Vector3.UP*1.2
			emit(CHIP,at,v,size*dice.randf_range(.62,1.2),c,dice.randf_range(.24,.43),18.,dice.randf_range(9.,25.))
	if key!="leaf":
		var size=.31 if key=="soil" else .19
		emit(SMOKE,at,n*.57+Vector3.UP*.7,Vector3.ONE*size,Color(palette[2],.62),.38)

func explode(point:Vector3,radius:float,pulse=false):
	if radius<=0.: return
	var hot=Color("caffff" if pulse else "fffed2")
	var middle=Color("34faff" if pulse else "ffca17")
	var rim=Color("2a9afc" if pulse else "ff6015")
	var smoke=Color("519ecf" if pulse else "62505a",.72)
	var at=point+Vector3.UP*.1
	emit(RING,at,Vector3.ZERO,Vector3.ONE*radius,middle,.31)
	# A high central flare above a low crown of smaller pockets of flame.
	emit(FLAME,at,Vector3.UP*radius*1.32,Vector3(.211,.255,.211)*radius,hot,.33)
	for i in 8:
		var d=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/8)
		var v=(d*.86+Vector3.UP*dice.randf_range(.2,.94))*radius
		emit(FLAME,at+d*radius*.07,v,Vector3.ONE*radius*dice.randf_range(.088,.129),rim if i%2 else middle,.32+.04*(i%3))
		emit(SMOKE,at+d*radius*.1,v*.78+Vector3.UP*.8,Vector3.ONE*radius*.21,smoke,.8+.12*(i%3),1.5)
	# Interleave steep and shallow rays so the profile reads from every side.
	for i in 20:
		var d=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/20)
		d.y=dice.randf_range(.14,.52) if i%2 else dice.randf_range(1.,3.7)
		var reach=d.normalized()*radius*dice.randf_range(.73,.92)
		var size=Vector3(.075,.36,.075)*radius
		emit(SPARK,at,reach,size,hot if i%3 else middle,.36,0.,0.,null,Vector3.UP,true)
		if i%2==1:
			emit(CHIP,at,d*radius*1.42,Vector3(.066,.125,.062),rim,.52,15.,14.)

func break_cover(point):
	for i in 9:
		var v=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/9)*dice.randf_range(1.5,3.8)
		v.y=dice.randf_range(1.,4.3)
		emit(CHIP,point,v,Vector3(.115,.32,.09),Color(SURFACES.wood[i%2]),.56,18.,12.)
		if i%3==0: emit(SMOKE,point,v*.47,Vector3.ONE*.42,Color("efbe88",.55),.51)
