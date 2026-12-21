extends RefCounted

# Share the same baked preview between caches. Only the most valuable
# weapon or gear piece is shown, and only at close range.
var models={}
const PRIZES=preload("res://scripts/world/treasures.gd").NAMES

const Pickups=preload("res://scripts/art/gear_pickups.gd")
const GEAR=["Helmet","Pack","Vest","Sight","Medkit","Acorn grenade","Bark plate","Battery","Wild honey"]
const HINGE=Vector3(0,.56,-.43)
var shafts={}
var open_box:Mesh
var open_lid:Mesh

func satchel():
	var m=Carve.new()
	Pickups.pack(m,false,true)
	for i in m.v.size():
		m.v[i]=m.v[i]*1.49+Vector3.UP*.36
	return m.bake()

func beacon(entry):
	var tier=0
	for id in entry.items: tier=maxi(tier,Catalog.ITEMS[id][2])
	if entry.get("tier",-1)==tier: return
	entry.tier=tier
	if entry.has("shaft"):
		entry.shaft.queue_free()
		entry.erase("shaft")
	if tier<1 or entry.place=="Windfall": return
	if not shafts.has(tier):
		var m=Carve.new()
		var tone=Catalog.COLORS[tier]
		var end=Vector3.UP*(1.3+tier*.54)
		m.beam(Vector3.ZERO,end,.049,.012,tone,5)
		for s in [-1,1]: m.beam(end,end+Vector3.UP*s*.16,.11,.002,tone,5)
		var mesh=m.bake()
		var paint=StandardMaterial3D.new()
		paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.vertex_color_use_as_albedo=true
		mesh.surface_set_material(0,paint)
		shafts[tier]=mesh
	var shaft=MeshInstance3D.new()
	shaft.mesh=shafts[tier]
	entry.object.add_child(shaft)
	shaft.scale=Vector3.ONE/entry.object.scale.x
	shaft.position=Vector3(.48,.5,0)
	shaft.visibility_range_end=14+5*tier
	shaft.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	entry.shaft=shaft

func refresh(entry):
	beacon(entry)
	var id=""
	for key in entry.items:
		if key in PRIZES or key in Catalog.CHARMS:
			id=key
			break
		if key not in Catalog.GUNS and key not in GEAR: continue
		if id=="" or Catalog.ITEMS[key][2]>Catalog.ITEMS[id][2]: id=key
	if entry.get("featured","")==id: return
	entry.featured=id
	if entry.has("preview"):
		entry.preview.hide()
		entry.preview.queue_free()
		entry.erase("preview")
	var marker=entry.marker
	marker.position.y=1.24
	marker.modulate=Color("ffd576")
	marker.text="◆"
	marker.font_size=96
	marker.visibility_range_end=17
	if entry.has("radiance"):
		entry.radiance.queue_free()
		entry.erase("radiance")
	if id=="": return
	if Catalog.ITEMS[id][2]>=3:
		var glow=OmniLight3D.new()
		glow.position=Vector3.UP
		glow.light_color=Catalog.color(id)
		glow.light_energy=3.0
		glow.omni_range=3.8
		glow.distance_fade_enabled=true
		glow.distance_fade_begin=14
		glow.distance_fade_length=5
		entry.object.add_child(glow)
		entry.radiance=glow
		var aura=Carve.new()
		for i in 24:
			var a=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/24)*.88
			aura.beam(a,a.rotated(Vector3.UP,TAU/24),.022,.022,glow.light_color,5)
			if i%3==0: aura.beam(a,a+Vector3.UP*.43,.041,.001,glow.light_color,5)
		var rim=aura.attach(glow,Vector3.DOWN*.88,25)
		var paint=StandardMaterial3D.new()
		paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.vertex_color_use_as_albedo=true
		rim.material_override=paint
	if not models.has(id): models[id]=build(id)
	var preview=MeshInstance3D.new()
	preview.mesh=models[id]
	preview.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	preview.visibility_range_end=18
	var size=1.25/entry.object.scale.x
	preview.scale=Vector3.ONE*size
	preview.position.y=.8+.64*size
	if id in Catalog.GUNS:
		# Turn the slingshot so both fork tips and the pouch remain visible.
		preview.rotation.y=.61 if id=="Sling" else PI*.5
		var center=preview.mesh.get_aabb().get_center().rotated(Vector3.UP,preview.rotation.y)
		preview.position.x=-center.x*size
		preview.position.z=-center.z*size
		if id=="Bow": preview.position.y+=.34
	entry.object.add_child(preview)
	entry.preview=preview
	marker.position.y=preview.position.y+(.88 if id=="Bow" else .52)*size
	marker.modulate=Catalog.color(id)
	marker.outline_size=12

func build(id):
	if id in PRIZES: return preload("res://scripts/art/settlements.gd").prize(PRIZES.find(id)).bake()
	if id=="Acorn grenade": return preload("res://scripts/art/forest_gear.gd").grenade().bake()
	if id=="Bark plate": return preload("res://scripts/art/forest_gear.gd").plate().bake()
	if id in Catalog.GUNS:
		return preload("res://scripts/art/weapon.gd").mesh_for(id,{})
	var m=Carve.new()
	var gold="ffca39"
	match id:
		"Breeze feather","Hunter fang","Queen heart":
			var tint=Catalog.COLORS[Catalog.ITEMS[id][2]]
			for i in 12:
				var a=Vector3.RIGHT.rotated(Vector3.BACK,TAU*i/12)
				m.beam(Vector3.UP*.33+a*.09,Vector3.UP*.33+a.rotated(Vector3.BACK,TAU/12)*.09,.022,.022,gold,5)
			if id=="Breeze feather":
				m.beam(Vector3.UP*.29,Vector3(.13,-.34,0),.035,.01,"fff5ed")
				for i in 7:
					var base=Vector3(.016*i,.23-i*.068,0)
					for side in [-1,1]:
						var tip=base+Vector3(side*(.16-.013*i),-.14,0)
						m.beam(base,tip,.059,.008,tint if side==1 else "48ffe4",6)
			elif id=="Hunter fang":
				m.beam(Vector3.UP*.22,Vector3(.08,-.12,0),.17,.09,"fff5da")
				m.beam(Vector3(.08,-.12,0),Vector3(-.1,-.36,0),.09,.004,"ffe4af")
				m.beam(Vector3.UP*.18,Vector3.UP*.27,.18,.16,tint)
			else:
				for side in [-1,1]:
					m.oval(Vector3(.13*side,.09,0),Vector3(.18,.19,.16),"ec3856",9,4)
				m.beam(Vector3.UP*.08,Vector3.DOWN*.34,.294,.015,"b81246",8)
				m.oval(Vector3(0,0,.2),Vector3(.09,.12,.07),tint,6,4)
		"Pack","Medkit": Pickups.pack(m,id=="Medkit")
		"Helmet": Pickups.helmet(m)
		"Vest": Pickups.vest(m)
		"Wild honey": Pickups.honey(m)
		"Battery": Pickups.battery(m)
		"Sight":
			preload("res://scripts/art/woodcraft.gd").scope(m,Vector3(0,.05,.334),.669,.174)
			m.block(Vector3(0,-.131,.05),Vector3(.189,.091,.352),gold)
			for i in m.v.size():
				m.v[i]=m.v[i].rotated(Vector3.UP,PI*.5)
				m.normals[i]=m.normals[i].rotated(Vector3.UP,PI*.5)
	return m.bake()

# The closed and open crate share the same parts. Each lid pivots independently.
func open_chest(entry):
	if entry.drop or entry.has("lid"): return
	if not open_box:
		var chest=Carve.new()
		Woodland.crate_base(chest,Vector3.ZERO)
		for side in [-1,1]:
			chest.oval(Vector3(side*.21,.286,.06),Vector3(.19,.16,.17),"ffcf46")
		open_box=chest.bake()
		var lid=Carve.new()
		Woodland.crate_lid(lid,-HINGE)
		open_lid=lid.bake()
	entry.object.mesh=open_box
	entry.lid=MeshInstance3D.new()
	entry.lid.mesh=open_lid
	entry.object.add_child(entry.lid)
	entry.lid.position=HINGE
	entry.lid.create_tween().tween_property(entry.lid,"rotation:x",-1.84,.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func inspect_mesh(id):
	if id in Catalog.CHARMS or id in PRIZES or id in Catalog.GUNS or id in GEAR:
		if not models.has(id): models[id]=build(id)
		return models[id]
	var m=Carve.new()
	if id=="Acorns":
		preload("res://scripts/art/forest_gear.gd").nut(m,Vector3.ZERO,.4)
	elif id in ["Amber","Royal resin","Royal jelly","Antidote"]:
		var col={"Amber":"ff9623","Antidote":"60e599"}.get(id,"ce76ff")
		m.beam(Vector3.DOWN*.38,Vector3.UP*.32,.27,.27,col,10)
		for s in [-1,1]:
			m.beam(Vector3.UP*.32*s,Vector3.UP*.41*s,.29,.29,"65302a",10)
		m.beam(Vector3.UP*.41,Vector3.UP*.52,.14,.11,"eeb54e")
		m.block(Vector3(.08,0,.27),Vector3(.055,.49,.025),"fff9ca")
	else:
		var col=Catalog.color(id)
		m.block(Vector3.ZERO,Vector3(.72,.43,.44),"9a4c2b")
		for s in [-1,1]:
			m.block(Vector3(.23*s,0,0),Vector3(.07,.46,.48),col)
			m.oval(Vector3(0,0,s*.24),Vector3(.108,.11,.03),"ffc929")
	return m.bake()
