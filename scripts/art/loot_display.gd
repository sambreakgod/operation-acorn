extends RefCounted

# Share the same baked preview between caches. Only the most valuable
# weapon or gear piece is shown, and only at close range.
var models={}
const PRIZES=preload("res://scripts/world/treasures.gd").NAMES

var shafts={}
func satchel():
	var m=Carve.new()
	m.oval(Vector3(0,.42,0),Vector3(.51,.48,.35),"17596b",10,6)
	m.block(Vector3(0,.38,.28),Vector3(.71,.44,.23),"218d82")
	m.beam(Vector3(-.46,.77,0),Vector3(.46,.77,0),.184,.184,"f69e39")
	for s in [-1,1]:
		m.block(Vector3(s*.24,.42,.399),Vector3(.09,.51,.045),"523128")
		m.block(Vector3(s*.24,.45,.433),Vector3(.145,.123,.041),"ffdb51")
		m.beam(Vector3(.28*s,.77,0),Vector3(.34*s,.77,0),.199,.199,"613a32")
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
		if key not in Catalog.GUNS and key not in ["Helmet","Pack","Vest","Sight","Medkit","Acorn grenade","Bark plate"]: continue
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
		preview.rotation.y=PI*.5
		preview.position.x=preview.mesh.get_aabb().get_center().z*-size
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
		return preload("res://scripts/art/weapon.gd").build(id,{}).bake()
	var m=Carve.new()
	var ink="25344a"
	var gold="ffca39"
	var green="128682"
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
		"Pack","Medkit":
			var medic=id=="Medkit"
			m.block(Vector3.ZERO,Vector3(.63,.48,.34),"dd4854" if medic else green)
			m.beam(Vector3(-.33,.24,0),Vector3(.33,.24,0),.105,.105,ink)
			for side in [-1,1]:
				var pos=Vector3(0,0,.18*side)
				if medic:
					for angle in [0,PI/2]: m.block(pos,Vector3(.3,.09,.04),"fff4dc",Vector3(0,0,angle))
				else:
					for x in [-.17,.17]:
						m.block(pos+Vector3.RIGHT*x,Vector3(.08,.5,.05),ink)
						m.block(pos*1.19+Vector3.RIGHT*x,Vector3(.12,.1,.03),gold)
		"Helmet":
			m.oval(Vector3.ZERO,Vector3(.39,.27,.36),green,14)
			m.beam(Vector3.DOWN*.13,Vector3.DOWN*.04,.405,.405,ink,16)
			m.block(Vector3(0,.02,.35),Vector3(.25,.14,.08),gold)
		"Vest":
			m.block(Vector3.ZERO,Vector3(.6,.55,.33),ink)
			for x in [-.21,.21]: m.oval(Vector3(x,.27,0),Vector3(.12,.13,.16),green)
			for i in 3: m.block(Vector3(0,.14-i*.16,.18),Vector3(.53,.12,.06),green)
		"Sight":
			m.beam(Vector3.LEFT*.28,Vector3.RIGHT*.28,.14,.14,ink)
			for x in [-.26,.26]: m.beam(Vector3.RIGHT*x,Vector3.RIGHT*x*1.13,.16,.16,"57ffe2")
			m.block(Vector3.DOWN*.16,Vector3(.34,.12,.19),gold)
	return m.bake()

# Preserve the chest's collision and all loot state while replacing the closed lid.
func open_chest(entry):
	if entry.drop or entry.has("lid"): return
	var chest=Carve.new()
	chest.block(Vector3.UP*.32,Vector3(1.15,.64,.83),"167877")
	chest.block(Vector3.UP*.644,Vector3(.98,.022,.7),"352336")
	for side in [-1,1]:
		chest.block(Vector3(side*.39,.34,0),Vector3(.11,.68,.91),"ff9126")
		chest.oval(Vector3(side*.21,.65,.06),Vector3(.19,.12,.17),"ffcf46")
	entry.object.mesh=chest.bake()
	var lid=Carve.new()
	lid.block(Vector3.BACK*.44,Vector3(1.19,.117,.872),"19bea7")
	lid.block(Vector3(0,.07,.44),Vector3(.26,.024,.26),"ffbe39",Vector3(0,.785,0))
	entry.lid=lid.attach(entry.object,Vector3(0,.71,-.436))
	entry.lid.create_tween().tween_property(entry.lid,"rotation:x",-1.84,.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func inspect_mesh(id):
	if id in Catalog.CHARMS or id in PRIZES or id in Catalog.GUNS or id in ["Helmet","Pack","Vest","Sight","Medkit","Acorn grenade","Bark plate"]: return build(id)
	var m=Carve.new()
	if id=="Acorns":
		preload("res://scripts/art/forest_gear.gd").nut(m,Vector3.ZERO,.4)
	elif id in ["Amber","Royal resin","Royal jelly","Battery","Antidote"]:
		var col={"Amber":"ff9623","Battery":"29aeef","Antidote":"60e599"}.get(id,"ce76ff")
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
