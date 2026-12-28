class_name Oakwood
extends Node3D

const LIMIT=128
const EDGE=140
const Trail=preload("res://scripts/world/outer_trail.gd")
var trail=Trail.new()

const DENS={"Honeybell":Vector2(-44,42),"Clover End":Vector2(46,44)}
const PLACES={
	"The Great Oak":Vector2.ZERO, "Ant Colony":Vector2(-38,-30),
	"Abandoned Outpost":Vector2(-42,21), "The Pond":Vector2(43,25),
	"Scrap Heap":Vector2(42,-22), "Mushroom Grove":Vector2(-21,48),
	"The Fallen Log":Vector2(12,34), "Queen's Hollow":Vector2(1,-52),
	"Signal Ridge":Vector2(81,-65),"Field Hospital":Vector2(-76,75)
}
const EXITS=[Vector2(17,59),Vector2(-62,0),Vector2(54,-50)]
const CALLSIGNS=["Kestrel","Osprey","Merlin"]
const SPAWNS=[Vector2(0,69),Vector2(-67,-47),Vector2(67,4),Vector2(32,-68)]
const TABLES={
	"Signal Ridge":["Precision","Sight","Tactical"],"Field Hospital":["Medkit","Antidote","Pack"],
	"The Great Oak":["Rifle","Precision","Tactical","Amber"],"Ant Colony":["Battery","Amber","Antidote"],
	"Abandoned Outpost":["Scatter","Pistol","Helmet","Vest","Bow","Launcher"],"The Pond":["Cap","Amber","Energy nut"],
	"Scrap Heap":["Scrap","Battery","Sight","Cap","Blaster"],"Mushroom Grove":["Medkit","Antidote","Bandage"],
	"The Fallen Log":["Pack","Decoy","Cap"],"Queen's Hollow":["Amber","Rifle","Battery"]
}
var trees=[]
const Flora=preload("res://scripts/art/undergrowth.gd")
var skyline
var drift
var daylight
var pond_fx=preload("res://scripts/world/pond.gd").new()
var caches=[]
var displays=preload("res://scripts/art/loot_display.gd").new()
var beacons=[]
var obstacles=[]
var rng=RandomNumberGenerator.new()
var oak_meshes=[]
var branch_sets=[]
var high_paths=[]
var far_meshes=[]
var light
var env
var dust
var lamp
var terra
var lod=[]
var crate_mesh
var pack_mesh
var tree_lods=[]
var weather=ShaderMaterial.new()
var leaves=ShaderMaterial.new()
var sight_materials=[]
var autumn=false
var bark=ShaderMaterial.new()
var last_moon=-1.0
var economy=0
var detail_key=Vector2i(-1,-1)
var sky_wait=0.0
var sky_at=-100.0

func set_autumn(enabled):
	if enabled==autumn: return
	autumn=enabled
	leaves.set_shader_parameter("autumn",autumn)
	bark.set_shader_parameter("autumn",autumn)
	weather.set_shader_parameter("autumn",autumn)

func prepare_camera_cover():
	# Material overrides are local to this raid. Never modify the Carve
	# material shared by the squirrel, its weapons and the entire forest.
	var cover=ShaderMaterial.new()
	cover.shader=preload("res://assets/cover.gdshader")
	sight_materials=[cover,leaves,weather,oak_meshes[0].surface_get_material(0)]
	for node in get_children():
		if node==terra or node.has_meta("grip") or not node is MeshInstance3D or node.material_override: continue
		if node.mesh is ArrayMesh and node.mesh.surface_get_material(0)==Carve.paint:
			node.material_override=cover
	# Keep actual terrain opaque below the camera, including on steep slopes.
	terra.material_override=weather.duplicate()
	terra.material_override.set_shader_parameter("terrain",true)

func camera_clearance(depth,feet):
	for mat in sight_materials:
		mat.set_shader_parameter("clearance",Vector2(depth,feet+.08))

static func height(x,z):
	var base=1.31*sin(.085*x)*cos(.092*z)+.87*sin(z*.142+x*.05)+.42*cos(x*.22-z*.121)
	var rim=smoothstep(70,94,max(abs(x),abs(z)))
	base+=rim*(3.8+1.6*sin(.14*x+.12*z))
	var edge=maxf(absf(x),absf(z))
	if edge>=96:
		# Level the circuit between the old ridge and the outer bank.
		var grade=smoothstep(96,105,edge)
		return lerpf(base,4.3,grade)+smoothstep(119,135,edge)*4
	if x>75 and x<95 and absf(z)<26:
		var tunnel=(1-smoothstep(3,7,absf(x-82)))*(1-smoothstep(12,26,absf(z)))
		var vault=(1-smoothstep(2,6,absf(z)))*(1-smoothstep(2,6,absf(x-88)))
		return lerpf(base,-5,maxf(tunnel,vault))
	var pond=Vector2(x-43,z-25).length()
	base=lerp(-1.95,base,smoothstep(8,14,pond))
	for center in DENS.values():
		var dx=abs(x-center.x)
		var dz=z-center.y
		if dx<7 and dz> -13 and dz<17:
			var ramp=smoothstep(6,17,dz)
			var floor_y=lerpf(-5.0,base,ramp)
			return lerpf(floor_y,base,smoothstep(3,7,maxf(dx,-dz-6)))
	var a=abs(x+38)
	var b=abs(z+30)
	var tunnels=max(min(5-a,20-b),min(5-b,20-a))
	return lerp(base,-5.0,smoothstep(-4,3,tunnels))

static func at(p):
	return Vector3(p.x,height(p.x,p.y),p.y)

static func flat(p):
	return Vector2(p.x,p.z)

func landscape():
	var m=Carve.new()
	var paths=[]
	var banks={}
	for point in PLACES.values()+EXITS+SPAWNS: paths.append(point)
	# Interpolate a continuous trail mask across shared corners. Keep the
	# original triangle order and RNG stream for collisions and world layout.
	# Adjacent cells use the same corner heights and trail values.
	var stride=EDGE+1
	var corners=PackedVector3Array()
	var meadow=PackedColorArray()
	var mask=PackedVector2Array()
	for x in range(-EDGE,EDGE+1,2):
		for z in range(-EDGE,EDGE+1,2):
			var p=Vector2(x,z)
			var dist=Trail.trail(p)
			for end in paths:
				dist=minf(dist,p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2.ZERO,end)))
			corners.append(at(p))
			var green=Color("27835a").lerp(Color("a7c53e"),.5+.45*sin(x*.16+cos(z*.31)*3))
			meadow.append(Color("824053") if corners[-1].y< -2.7 else green)
			var trail_weight=1.-smoothstep(.65,4.45,dist-.54*sin(z*.3)-.36*sin(x*.71))
			mask.append(Vector2(trail_weight,0))
			# Tufts follow the actual painted trail edges. Reuse the grass batches
			# and the terrain corners, without extra raycasts or scatter RNG.
			if trail_weight>.026 and trail_weight<.42 and corners[-1].y> -2.4 and p.distance_squared_to(PLACES["The Pond"])>110.:
				var cell=Vector2i(floori(x/20.)*20,floori(z/20.)*20)
				if not banks.has(cell): banks[cell]=[]
				var a=sin(x*7.31+z*19.7)*13.
				var size=.96+.26*cos(a)
				banks[cell].append(Transform3D(Basis(Vector3.UP,a).scaled(Vector3.ONE*size),corners[-1]+Vector3.UP*.018))
	var first=0
	for x in range(-EDGE,EDGE,2):
		for z in range(-EDGE,EDGE,2):
			var across=first+stride
			# Interpolate the meadow across shared corners rather than tinting
			# each two-metre square. Keep the original scatter draws in order.
			var shade=(rng.randf() if x>=-90 and x<90 and z>=-90 and z<90 else .45)*.028
			var tint=meadow[first].darkened(shade)
			m.quad(corners[first],corners[across],corners[across+1],corners[first+1],tint)
			m.colors[-5]=meadow[across]
			m.colors[-4]=meadow[across+1]
			m.colors[-2]=meadow[across+1]
			m.colors[-1]=meadow[first+1]
			m.uv.append(mask[first])
			m.uv.append(mask[across])
			m.uv.append(mask[across+1])
			m.uv.append(mask[first])
			m.uv.append(mask[across+1])
			m.uv.append(mask[first+1])
			first+=1
		first+=1
	terra=m.attach(self)
	terra.material_override=weather
	terra.create_trimesh_collision()
	for child in terra.get_children():
		if child is StaticBody3D: child.set_meta("surface","soil")
	for i in [-1,1]:
		solid(Vector3(i*(LIMIT+1),6,0),Vector3(1,120,2*EDGE),false)
		solid(Vector3(0,6,i*(LIMIT+1)),Vector3(2*EDGE,120,1),false)
	return banks

# Rays return the body, including for secondary shapes such as oak branches.
func solid(pos,size,climbable=true,surface="wood"):
	var body=StaticBody3D.new()
	body.set_meta("surface",surface)
	var node=CollisionShape3D.new()
	if size is Vector3:
		var box=BoxShape3D.new()
		box.size=size
		node.shape=box
	else:
		var cylinder=CylinderShape3D.new()
		cylinder.radius=size.x
		cylinder.height=size.y
		node.shape=cylinder
	body.add_child(node)
	add_child(body)
	body.position=pos
	if climbable: body.add_to_group("climb")
	return body

func put(mesh,p,scale3=Vector3.ONE,limit=0):
	var obj=MeshInstance3D.new()
	obj.mesh=mesh
	add_child(obj)
	obj.position=p
	obj.scale=scale3
	obj.rotation.y=rng.randf_range(-PI,PI)
	obj.visibility_range_end=limit
	return obj

func plant(p,r):
	var point=at(p)
	var index=trees.size()%3
	var high=put(oak_meshes[index],point,Vector3(r,max(1,r*.4),r),38 if r<4 else 90)
	var low=MeshInstance3D.new()
	low.mesh=far_meshes[index]
	add_child(low)
	low.transform=high.transform
	if r<4: tree_lods.append([high,low])
	low.visibility_range_begin=high.visibility_range_end
	low.visibility_range_end=112
	low.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var top=25.9*high.scale.y
	var trunk=solid(point+Vector3.UP*(top*.5-1),Vector2(r,top+2))
	# Use the same branch endpoints, rotation and scale as the rendered oak.
	for fork in branch_sets[index]:
		for i in 2:
			var a=high.global_transform*fork[i]-point
			var b=high.global_transform*fork[i+1]-point
			var limb=CollisionShape3D.new()
			var shape=BoxShape3D.new()
			var width=(.76 if i==0 else .39)*r
			shape.size=Vector3(width,.63 if i==0 else .34,a.distance_to(b)+.14)
			limb.shape=shape
			trunk.add_child(limb)
			limb.add_to_group("limb")
			limb.position=(a+b)*.5+point-trunk.position
			limb.basis=Basis.looking_at(b-a)

	trees.append([p,r])
	obstacles.append([p,r])

func scatter(banks):
	var rocks=[Woodland.rock(),Woodland.rock(),Woodland.rock()]
	for i in 370:
		var p=Vector2(rng.randf_range(-78,78),rng.randf_range(-78,78))
		var radius=rng.randf_range(1,2.34)
		if abs(p.x)<5 and p.y>0: continue
		if not clear(p,radius+1.5): continue
		if i%3:
			plant(p,radius)
		else:
			put(rocks[i%rocks.size()],at(p),Vector3.ONE*radius,77)
			solid(at(p),Vector2(radius,1.55*radius),true,"stone")
			obstacles.append([p,radius])
	for i in 160:
		var p=Vector2(rng.randf_range(-96,96),rng.randf_range(79,96)*(-1 if i%2 else 1))
		if i%4<2: p=Vector2(p.y,p.x)
		if not clear(p,3.6): continue
		if i%3: plant(p,rng.randf_range(1.1,2.4))
		else:
			put(rocks[i%3],at(p),Vector3.ONE*2,61)
			solid(at(p),Vector2(2,3),true,"stone")
			obstacles.append([p,2])
	var tree_state=rng.state
	for i in range(-136,137,8):
		for p in [Vector2(i,-136),Vector2(i,136),Vector2(-136,i),Vector2(136,i)]:
			put(far_meshes[abs(i)%3],at(p),Vector3(3.8,1.65,3.8),109)
	# Preserve the original scatter sequence in the inner 200 metres.
	rng.state=tree_state
	for i in 108: rng.randf()
	var shapes=[]
	var caps=[]
	for kind in 4: shapes.append(Woodland.cluster(kind,caps))
	var border=RandomNumberGenerator.new()
	border.seed=813
	for x in range(-EDGE,EDGE,20):
		for z in range(-EDGE,EDGE,20):
			var outer=x< -100 or x>=100 or z< -100 or z>=100
			var stream=border if outer else rng
			for kind in 4:
				var multi=MultiMesh.new()
				multi.transform_format=MultiMesh.TRANSFORM_3D
				multi.mesh=shapes[kind]
				var count=[3,4,41,23][kind] if outer else [4,5,84,48][kind]
				var tufts=banks.get(Vector2i(x,z),[]) if kind==2 else []
				multi.instance_count=count+tufts.size()
				for j in tufts.size(): multi.set_instance_transform(j,tufts[j])
				for j in count:
					var p=Vector2(x+stream.randf()*20,z+stream.randf()*20)
					var scale3=stream.randf_range(.54,1.55)
					var seat=at(p)+Vector3.UP*.046
					if maxf(absf(p.x),absf(p.y))>96 and Trail.trail(p)<2: seat.y-=3
					if p.distance_squared_to(PLACES["The Pond"])<102: seat.y-=3
					if p.x>78 and p.x<92 and absf(p.y)<20: seat.y-=5
					for den in DENS.values():
						var delta=p-den
						# Keep the seeded foliage distribution outside both open lodges.
						if (absf(delta.x-6)<3.3 and absf(delta.y-18)<3.3) or (absf(delta.x+5)<3.3 and absf(delta.y-25)<3.3):
							seat.y-=3.0
						if absf(delta.x)<4 and delta.y> -5 and delta.y<15:
							seat.y-=5.0
					multi.set_instance_transform(j+tufts.size(),Transform3D(Basis(Vector3.UP,stream.randf()*TAU).scaled(Vector3.ONE*scale3),seat))
				var clump=MultiMeshInstance3D.new()
				clump.multimesh=multi
				clump.material_override=leaves
				clump.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				clump.visibility_range_end=34
				add_child(clump)
				lod.append(clump)
	for i in 65:
		var p=PLACES["Mushroom Grove"]+Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf_range(2,12)
		var size=rng.randf_range(1.3,4.6)
		var offset=p-PLACES["Mushroom Grove"]
		if offset.length()<8.5 or (abs(offset.x)<4 and offset.y>0): size=.35
		var grove=put(shapes[0],at(p),Vector3.ONE*size,54)
		grove.material_override=weather
		for cap in caps:
			var h=cap[1]*grove.scale.x
			if h<.53: continue
			var tip=grove.global_transform*cap[0]
			solid(tip-Vector3.UP*h*.31,Vector2(.14*h,1.42*h),true,"leaf")
			solid(tip+Vector3.UP*h*.06,Vector2(.48*h,.48*h),true,"leaf")

func detail(high,economy_level=0):
	var key=Vector2i(int(high),economy_level)
	if key==detail_key: return
	detail_key=key
	economy=economy_level
	if drift: drift.detail(high,economy)
	pond_fx.detail(economy)
	if skyline:
		for patch in skyline.litter: patch.visibility_range_end=34 if high else [16,13,10][economy]
	# Keep tree silhouettes and collision-bearing scenery at the existing
	# mobile distances. Only reduce non-colliding ground decoration farther.
	for pair in tree_lods:
		pair[0].visibility_range_end=38 if high else 23
		pair[1].visibility_range_begin=pair[0].visibility_range_end
		pair[1].visibility_range_end=112 if high else 78
	for clump in lod:
		clump.visibility_range_end=34 if high else [19,16,13][economy]
		var multi=clump.multimesh
		multi.visible_instance_count=-1 if high else mini(multi.instance_count,maxi(2 if economy==0 else 1,int(multi.instance_count*[.55,.34,.22][economy])))
	dust.amount=165 if high else [74,40,20][economy]
	for mat in [leaves,weather,bark]:
		mat.set_shader_parameter("economy",economy>0)
	if terra: terra.material_override.set_shader_parameter("economy",economy>0)

func field_sites():
	for name_ in ["Signal Ridge","Field Hospital"]:
		var ridge=name_=="Signal Ridge"
		var base=at(PLACES[name_])
		var m=Carve.new()
		var canvas="586544" if ridge else "ceaf72"
		# Open bivouac, storm ropes, split pole and hanging lamp.
		for side in [-1,1]:
			for end in [-1,1]:
				var pole=Vector3(side*3,2.7,end*2.65)
				m.beam(pole-Vector3.UP*5,pole+Vector3.UP*.32,.143,.106,"553221")
				solid(base+pole-Vector3.UP*2.3,Vector2(.14,5))
				m.beam(pole,Vector3(side*4.4,-.7,end*3.6),.032,.031,"dbb879",5)
				m.beam(pole,Vector3(0,3.96,end*2.65),.089,.093,"5a3627")
			for i in 8:
				var a=Vector3(0,3.96,(i-4)*.7)
				var b=a+Vector3(side*3.33,-1.39,0)
				m.quad(a,b,b+Vector3.BACK*.7,a+Vector3.BACK*.7,Color(canvas).darkened(.055*(i%2)))
				m.tri(b,b+Vector3(.0,-.35,.36),b+Vector3.BACK*.7,"952e1a" if not ridge else "d1a443")
			var canopy=solid(base+Vector3(side*1.665,3.22,0),Vector3(3.61,.11,5.6),true,"leaf")
			canopy.rotation.z=-side*atan2(1.39,3.33)
			var box=Vector3(side*2.2,.25,0)
			m.block(box,Vector3(1,1.45,2.6),"604233")
			solid(base+box,Vector3(1,1.45,2.6))
			for end in [-1,1]:
				m.block(box+Vector3(0,.08,end*.91),Vector3(1.04,1.39,.12),"99805a")
			if not ridge:
				for size in [Vector3(.16,.035,.64),Vector3(.64,.035,.16)]:
					m.block(box+Vector3.UP*.76,size,"f34a31")
		if ridge:
			solid(base+Vector3(2,6,0),Vector2(.125,6),true,"metal")
			m.beam(Vector3(2,-1,0),Vector3(2,9,0),.14,.06,"403533")
			for y in [7,8,9]:
				m.beam(Vector3(.82,y,0),Vector3(3.18,y,0),.062,.061,"d4aa67")
			m.tri(Vector3(2,7,0),Vector3(2,5.6,0),Vector3(4.9,6,0),"ec5930")
		m.beam(Vector3.UP*3,Vector3.UP*4,.035,.035,"462819")
		m.oval(Vector3.UP*2.85,Vector3(.22,.31,.22),"ffda76")
		glow(base+Vector3.UP*2.7,"ffb441",7)
		m.attach(self,base,78).material_override=weather
		signpost(base+Vector3(-2,1,3),name_.to_upper())

func clear(p,r):
	if p.x>63-r and p.x<95+r and absf(p.y)<32+r: return false
	for den in DENS.values():
		if abs(p.x-den.x)<9+r and p.y>den.y-13-r and p.y<den.y+28+r: return false
	if abs(p.x-10)<r+2.45 and p.y>37 and p.y<74: return false
	if p.distance_to(PLACES["Ant Colony"])<23 or p.distance_to(PLACES["The Pond"])<15: return false
	for q in PLACES.values()+EXITS+SPAWNS:
		if p.distance_to(q)<r+7: return false
	for entry in obstacles:
		if entry[0].distance_to(p)<r+entry[1]: return false
	return true

func cache(pos,items,place="",drop=false):
	if not crate_mesh:
		var m=Carve.new()
		Woodland.crate(m,Vector3.ZERO)
		crate_mesh=m.bake()
		pack_mesh=displays.satchel()
	var obj=MeshInstance3D.new()
	obj.mesh=pack_mesh if place in ["Field salvage","Dropped kit","Lost kit"] else crate_mesh
	obj.position=pos
	obj.visibility_range_end=48
	add_child(obj)
	if drop:
		if place!="Bird delivery": obj.scale=Vector3.ONE*.6
	else:
		var box=solid(pos+Vector3.UP*.39,Vector3(1.19,.78,.86))
		box.reparent(obj)
	var marker=Label3D.new()
	marker.text="◆"
	marker.modulate=Color("ffd576")
	marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	marker.position.y=1.24
	marker.font_size=96
	marker.visibility_range_end=17
	obj.add_child(marker)
	var entry={"object":obj,"items":items,"place":place,"drop":drop,"marker":marker}
	caches.append(entry)
	displays.refresh(entry)

func loot(place):
	var item=TABLES[place].pick_random()
	var items={"Acorns":randi_range(7,23)}
	if place in ["The Great Oak","The Fallen Log"]: items["Bark plate"]=2
	if place=="Abandoned Outpost": items["Acorn grenade"]=2
	if place in ["Mushroom Grove","Field Hospital"]: items["Wild honey"]=2
	if place=="The Fallen Log": items["Spider silk"]=2
	if place=="The Great Oak": items["Fibre"]=4
	items[item]=1
	if item in Catalog.GUNS: items[Catalog.GUNS[item].ammo]=4 if item=="Launcher" else 18
	else: items["Seeds" if randf()<.5 else "Pebbles"]=12
	return items

func signpost(p,line):
	var m=Carve.new()
	solid(p-Vector3.UP*.4,Vector2(.1,2.04))
	solid(p+Vector3.UP*.41,Vector3(2.47,.57,.135))
	m.beam(Vector3.DOWN*1.45,Vector3.UP*.6,.094,.072,"482d24")
	m.block(Vector3.UP*.41,Vector3(2.47,.57,.13),"472e2a")
	m.beam(Vector3.UP*.68,Vector3.UP*.802,.161,.125,"e69831")
	m.oval(Vector3.UP*.887,Vector3(.147,.19,.147),"bc6729",8,4)
	m.oval(Vector3.UP*.99,Vector3(.176,.094,.176),"683922",8,4)
	m.beam(Vector3.UP*1.02,Vector3(.062,1.178,0),.037,.031,"eba441",5)
	for y in [.17,.65]:
		m.block(Vector3.UP*y,Vector3(2.44,.039,.144),"ae6536")
	for i in [-1,1]:
		m.block(Vector3(i*1.087,.419,0),Vector3(.098,.544,.15),"dda34e")
		for y in [.212,.604]:
			m.oval(Vector3(i*1.087,y,0),Vector3(.036,.036,.098),"ffed9b",6,3)
		var label=Label3D.new()
		add_child(label)
		label.text=line
		label.position=p+Vector3(0,.417,.082*i)
		label.rotation.y=0 if i==1 else PI
		label.font_size=43
		label.modulate=Color("ffe095")
		label.visibility_range_end=23
	m.attach(self,p,38)

func landmarks():
	var m=Carve.new()
	plant(Vector2.ZERO,5.0)
	plant(Vector2(15,0),2.2)
	plant(Vector2(-8,57),1.9)
	# Ledges leave the southern face open for ascent.
	for side in [-1,1]:
		var y=6.0 if side==1 else 9.0
		var center=Vector3(side*7,y,0)
		for i in range(-6,7):
			var inset=1.3 if abs(i)<=1 else 0.0
			m.block(center+Vector3(side*inset*.5,0,i*.399),Vector3(5-inset,.247,.396),Woodland.BARK.pick_random())
		# Open a real handhold beside the trunk so the capsule can pass.
		solid(center+Vector3(.65*side,0,0),Vector3(3.7,.24,5))
		for edge in [-1,1]:
			solid(center+Vector3(-1.85*side,0,edge*1.55),Vector3(1.3,.24,1.9))
		for z in [-2.28,2.28]:
			for dx in [1.2,2.2]:
				var peg=center+Vector3(dx*side,0,z)
				m.beam(peg,peg+Vector3.UP*2.7,.091,.068,"522f23")
				m.beam(peg+Vector3.UP*2.5,peg+Vector3.UP*2.65,.087,.087,"ffc145")
			for i in 4:
				m.block(center+Vector3(side*1.7,2.42-.19*i,z),Vector3(1.06,.194,.038),"e6a845" if i==1 else "a43420")
		for i in range(2,int(y*2)):
			var rung=Vector3(5.03*side,.5*i,0)
			m.beam(rung-Vector3.BACK*.46,rung+Vector3.BACK*.46,.087,.087,"d09751")
		signpost(Vector3(6.5*side,1,1.3),"↑   CROWN  /  %dm"%int(y))
		m.beam(center-Vector3.RIGHT*side*2-Vector3.UP*3.6,center+Vector3.RIGHT*side*2,.414,.256,"664024")
		cache(center+Vector3(0,.13,-1.36),loot("The Great Oak"),"The Great Oak")
	m.beam(Vector3(8,5.67,0),Vector3(15,5.67,0),.54,.43,"79503a")
	solid(Vector3(11,5.67,0),Vector3(6,.85,1))
	for place in PLACES:
		var p=PLACES[place]
		if place=="The Great Oak": continue
		if place=="The Pond": p+=Vector2(-11,0)
		if place=="Ant Colony": p+=Vector2(1.65,1.65)
		if place=="The Fallen Log": p.x+=1.08
		cache(at(p)+Vector3.UP*.09,loot(place),place)
	# Cross tunnels, timbered ceiling with four open slopes.
	for axis in [0,1]:
		var dim=Vector3(11,2,26) if axis==0 else Vector3(26,2,11)
		var mid=Vector3(-38,-.56,-30)
		solid(mid,dim)
		m.block(mid,dim,"704730")
		for i in range(-12,13,3):
			var cross=Vector3.RIGHT if axis==0 else Vector3.BACK
			var p=mid+Vector3.UP.cross(cross)*i
			m.beam(p-cross*4-Vector3.UP*1.14,p+cross*4-Vector3.UP*1.14,.16,.164,"35211b")
			for j in [-1,1]:
				var end=p+cross*3*j
				m.beam(end,end-Vector3.UP*5,.175,.246,"49282a")
				m.oval(end-Vector3.UP*1.8,Vector3(.21,.34,.21),"ff932e")
	for i in 4:
		var p=PLACES["Ant Colony"]+Vector2(9,1.65).rotated(i*PI/2)
		cache(at(p),loot("Ant Colony"),"Ant Colony")
		glow(at(p)+Vector3.UP*2,"ff7225",7)
	# Barricades and watch post
	for pair in [Vector2(-5,-4),Vector2(4,-4),Vector2(-4,4),Vector2(4,4)]:
		var p=at(PLACES["Abandoned Outpost"]+pair)
		for j in 11:
			var b=p+Vector3((j-5)*.39,-.55,0)
			m.beam(b,b+Vector3.UP*rng.randf_range(2.1,3.3),.25,.165,Woodland.BARK.pick_random())
		solid(p,Vector3(4.4,3.8,.39))
		m.block(p+Vector3.UP,Vector3(4.42,.231,.53),"43342e")
		cache(p+Vector3.BACK,loot("Abandoned Outpost"),"Abandoned Outpost")
	# Split log breastworks leave a clear lane up the middle of the trail.
	for spot in [Vector2(-3,55),Vector2(3,43),Vector2(-42,23),Vector2(38,-16)]:
		var base=at(spot)
		for j in 4:
			var row=base+Vector3.UP*(j*.34-.07)
			m.beam(row-Vector3.RIGHT*1.76,row+Vector3.RIGHT*1.76,.19,.18,Woodland.BARK[j%2],9)
		for side in [-1,1]:
			var post=base+Vector3(side*1.34,0,.19)
			m.beam(post-Vector3.UP*.65,post+Vector3.UP*1.17,.12,.11,"503035")
			m.beam(post+Vector3.UP*.92,post+Vector3.UP*1.08,.124,.12,"ffc440")
		solid(base+Vector3.UP*.38,Vector3(3.5,1.52,.55))
	# Hollow shell along Z
	var log_center=at(PLACES["The Fallen Log"])+Vector3.UP*1.18
	for i in range(-2,11):
		var a=i*TAU/16
		var p=log_center+Vector3(cos(a),sin(a),0)*2.33
		m.beam(p-Vector3.BACK*8,p+Vector3.BACK*8,.601,.57,Woodland.BARK.pick_random())
		solid(p,Vector3(.96,1.04,16)).rotation.z=a
		for side in [-1,1]:
			var cut=p+Vector3.BACK*side*8
			var axis=Vector3.BACK*side
			m.beam(cut,cut+axis*.08,.471,.48,"e6a45b")
			for j in 4:
				var size=.415-.087*j
				m.beam(cut+axis*(.08+j*.008),cut+axis*(.088+j*.008),size,size,"a9552c" if j%2==0 else "edb36d",10)
		if sin(a)>.35:
			for j in 4:
				var tuft=p+Vector3(cos(a)*.38,.38,-6+j*3.72+sin(i*3+j))
				m.oval(tuft,Vector3(.48,.29,.93),Woodland.MOSS[(i+j)%4],7,4)
	# Pond, lily pads and reeds
	var pond=Vector3(43,-.81,25)
	pond_fx.build(self)
	for i in 100:
		var d=Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
		if i%3:
			var p=pond+d*rng.randf_range(8.9,10.3)
			m.beam(p-Vector3.UP,p+Vector3.UP*1.5,.043,.031,"91a64a")
			for s in [-1,1]:
				var tilt=d.rotated(Vector3.UP,s*1.33+i)
				var ridge=p+tilt*.24+Vector3.UP*.71
				var side=tilt.cross(Vector3.UP)*.108
				var tip=p+tilt*(.63+.21*sin(i))+Vector3.UP*(.89+.27*cos(i))
				m.quad(p,ridge-side,tip,ridge,"65ab37")
				m.quad(p,ridge,tip,ridge+side,"b7d144")
			m.beam(p+Vector3.UP,p+Vector3.UP*1.6,.102,.086,"773c23")
		else:
			var leaf=pond+d*rng.randf_range(1,9)+Vector3.UP*.155
			m.oval(leaf,Vector3(.69,.052,.53),"74b144" if i%2 else "3c9860",10,4)
			for j in 5:
				var vein=Vector3.RIGHT.rotated(Vector3.UP,j*1.26)
				m.tri(leaf+Vector3.UP*.059,leaf+Vector3.UP*.057+vein.cross(Vector3.UP)*.03,leaf+vein*.49+Vector3.UP*.04,"add955")
			if i%9==0:
				Flora.bloom(m,leaf+Vector3.UP*.113,"ff769e",1.46)
				Flora.bloom(m,leaf+Vector3.UP*.169,"ffe8d8",.92)
	# Discarded cells and ring pulls
	for i in 10:
		var p=at(PLACES["Scrap Heap"]+Vector2.RIGHT.rotated(i*.628)*6)
		var end=p+Vector3(.64,rng.randf_range(2.1,4.5),0)
		m.beam(p-Vector3.UP,end,1,1,"28545a" if i%2 else "9b2924",18)
		m.beam(end-Vector3.UP*.81,end,1.08,1.01,"d79a46",18)
		m.beam(end,end+Vector3.UP*.24,.45,.43,"b3b3a3")
		var bottom=p-Vector3.UP
		var battery=solid((bottom+end)*.5,Vector2(1.015,bottom.distance_to(end)),true,"metal")
		battery.rotation.z=-atan2(.64,end.y-bottom.y)
	for i in 14:
		var p=at(PLACES["Queen's Hollow"]+Vector2.RIGHT.rotated(i*.449)*10)
		var peak=rng.randf_range(2,6)
		# Faceted amethyst pillars. The crown follows the height of the original
		# spike so a player can still judge which rocks block a shot.
		var axis=Vector3.RIGHT.rotated(Vector3.UP,i*.449)
		var base=p-Vector3.UP
		var hip=p+Vector3.UP*peak*.52
		var cap=p+Vector3.UP*peak
		m.beam(base,hip,1.32,.59,"422442",6,.26)
		m.beam(hip,cap,.59,.04,"ae63df",6,.29)
		for j in 3:
			var face=axis.rotated(Vector3.UP,TAU*j/3)
			var edge=face.cross(Vector3.UP)
			var point=hip+face*.56
			m.tri(point-edge*.21,cap+face*.04,point+edge*.21,"df97f2" if j else "96dbfa")
			m.tri(point-edge*.21,point+edge*.21,p+face*.94,"78439b")
		solid(p+Vector3.UP*.74,Vector2(.88,3.43),true,"stone")
		if peak>2.59: solid(p+Vector3.UP*(peak+2.36)*.5,Vector2(.34,peak-2.36),true,"stone")
		m.oval(p+Vector3.UP*.58,Vector3(.87,1.09,.91),"68345f",6,4)
	m.attach(self)
	var signs={Vector2(-2.7,61):"↑   GREAT OAK",Vector2(17,46):"↓   KESTREL",
		Vector2(-36,-13):"↑   COLONY",Vector2(-36,15):"↓   OUTPOST",Vector2(4,-38):"↑   QUEEN"}
	for point in signs:
		signpost(at(point)+Vector3.UP*1.23,signs[point])


func glow(p,col,radius):
	var bulb=OmniLight3D.new()
	add_child(bulb)
	bulb.position=p
	bulb.light_color=Color(col)
	bulb.omni_range=radius
	bulb.light_energy=1.7
	return bulb

func setup(hub,upgraded=false):
	rng.seed=11053
	weather.shader=preload("res://assets/woodland.gdshader")
	leaves.shader=weather.shader
	leaves.set_shader_parameter("foliage",true)
	var we=WorldEnvironment.new()
	env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled=true
	env.fog_density=.012 if hub else .0054
	env.fog_sun_scatter=.17
	we.environment=env
	add_child(we)
	light=DirectionalLight3D.new()
	add_child(light)
	light.directional_shadow_max_distance=39
	light.directional_shadow_split_1=.24
	light.directional_shadow_blend_splits=true
	light.shadow_opacity=.73
	light.shadow_normal_bias=1.18
	light.shadow_blur=1.35
	light.light_angular_distance=.55
	if not hub:
		daylight=ProceduralSkyMaterial.new()
		daylight.sky_curve=.37
		daylight.sun_angle_max=13
		daylight.sun_curve=.14
		env.sky=Sky.new()
		env.sky.sky_material=daylight
		env.background_mode=Environment.BG_SKY
	light.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	light.shadow_bias=.042
	lamp=glow(Vector3.ZERO,"ffdc92",12)
	dust=CPUParticles3D.new()
	dust.amount=165
	dust.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents=Vector3(13,6,13)
	dust.gravity=Vector3(.18,-.32,0)
	dust.lifetime=6
	dust.preprocess=3
	dust.angular_velocity_min=42
	dust.angular_velocity_max=133
	dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var leaf=QuadMesh.new()
	leaf.size=Vector2(.173,.173)
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var halo=GradientTexture2D.new()
	halo.width=32
	halo.height=32
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(.5,.5)
	halo.fill_to=Vector2(.99,.5)
	halo.gradient=Gradient.new()
	halo.gradient.offsets=PackedFloat32Array([0,.21,.31,1])
	halo.gradient.colors=PackedColorArray([Color.WHITE,Color.WHITE,Color(1,.88,.37,.38),Color(1,.71,.26,0)])
	mat.albedo_texture=halo
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	leaf.material=mat
	dust.mesh=leaf
	add_child(dust)
	cycle(0,Vector3.ZERO)
	bark.shader=weather.shader
	bark.set_shader_parameter("oak",true)
	for i in 3:
		branch_sets.append([])
		oak_meshes.append(Woodland.oak(i,branch_sets.back()))
		far_meshes.append(Woodland.distant_oak(i))
		oak_meshes[i].surface_set_material(0,bark)
		far_meshes[i].surface_set_material(0,bark)
	if hub:
		Woodland.cabin(upgraded).attach(self).material_override=weather
		put(oak_meshes[0],Vector3(-6,-2,-7),Vector3(3,1.4,3))
		for i in 25:
			put(far_meshes[i%3],Vector3(rng.randf_range(-38,38),-11,rng.randf_range(-42,-19)),Vector3(1.73,1,1.73))
		glow(Vector3(1,2,2),"ffbb67",6)
		return
	var banks=landscape()
	landmarks()
	field_sites()
	preload("res://scripts/world/canopy_run.gd").build(self)
	scatter(banks)
	Flora.scatter(self)
	skyline=preload("res://scripts/art/ridgeline.gd").new()
	skyline.build(self)
	preload("res://scripts/world/hamlets.gd").build(self)
	preload("res://scripts/world/high_paths.gd").build(self)
	preload("res://scripts/world/high_paths.gd").south_gap(self)
	preload("res://scripts/world/lantern_row.gd").build(self)
	for point in EXITS:
		beacons.append(Woodland.beacon().attach(self,at(point)))
		solid(at(point)+Vector3.UP*1.57,Vector2(.14,3.26))
		glow(at(point)+Vector3.UP*2,"4effb6",7)
	cache(at(Vector2(.85,63)),{"Acorns":12,"Scatter":1,"Cones":12,"Bark plate":2,"Acorn grenade":1,"Fibre":3},"Forward supply")
	for p in [Vector2(-22,3),Vector2(26,43),Vector2(-59,-56),Vector2(15,-31),Vector2(-31,61)]:
		cache(at(p),loot("Scrap Heap"),"Hidden stash")

	trail.build(self)
	preload("res://scripts/art/verge.gd").build(self)
	drift=preload("res://scripts/art/leaf_drift.gd").new()
	drift.build(self)

func cycle(t,p,dt=0.):
	if trail.sails: trail.sails.rotation.z=t*.51
	var dusk=smoothstep(1440,1530,t)
	var night=smoothstep(1510,1620,t)
	if night!=last_moon:
		last_moon=night
		for material in [leaves,weather,bark]:
			if material.shader: material.set_shader_parameter("moon",night)
		if terra: terra.material_override.set_shader_parameter("moon",night)
		if skyline: skyline.moonlight(night)
	light.light_color=Color("ffdb91" if autumn else "ffe6ad").lerp(Color("ff9259"),dusk).lerp(Color("83eaff"),night)
	light.light_energy=1.07-.26*night
	env.ambient_light_color=Color("a9cee6" if autumn else "b1e1f2").lerp(Color("b699b9"),dusk).lerp(Color("61abdb"),night)
	env.ambient_light_energy=.68-.06*night
	env.background_color=Color("79d9ff").lerp(Color("ff8462"),dusk).lerp(Color("09274d"),night)
	env.fog_light_color=Color("b2e6eb" if autumn else "91dcd5").lerp(env.background_color,dusk).lerp(Color("0d4b69"),night)
	if terra: terra.material_override.set_shader_parameter("scout",p)
	# Direct callers (setup, previews, tests) still update immediately.
	if dt<=0.: sync_sky(t,0.,0.)

	dust.position=p+Vector3.UP*4
	dust.color=Color("ffd66d8a").lerp(Color("fff386"),night)
	lamp.position=p+Vector3.UP*1.96
	lamp.light_energy=night*1.65


func sync_sky(t,rain,dt):
	# Procedural sky and sun changes can invalidate an environment map.
	# Slow colour changes need only a handful of updates per second.
	# Keep weather, storm flashes and the ordinary lighting at full rate.
	sky_wait-=dt
	if dt>0. and sky_wait>0. and absf(t-sky_at)<8.: return
	sky_wait=.25 if economy==0 else .5
	sky_at=t
	light.rotation_degrees=Vector3(-47+24*t/1800,-38+t*.056,0)
	if not daylight: return
	var dusk=smoothstep(1440,1530,t)
	var night=smoothstep(1510,1620,t)
	daylight.sky_top_color=Color("087ed5").lerp(Color("894b9e"),dusk).lerp(Color("061538"),night).lerp(env.background_color,rain*.91)
	daylight.sky_horizon_color=env.fog_light_color
	daylight.ground_horizon_color=env.fog_light_color
	daylight.ground_bottom_color=Color("53785b").lerp(Color("141833"),night)
