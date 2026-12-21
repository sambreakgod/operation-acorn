extends RefCounted

# Share the same baked preview between caches. Only the most valuable
# weapon or gear piece is shown, and only at close range.
var models={}

func refresh(entry):
	var id=""
	for key in entry.items:
		if key not in Catalog.GUNS and key not in ["Helmet","Pack","Vest","Sight","Medkit"]: continue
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
	if id=="": return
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
	if id in Catalog.GUNS:
		return preload("res://scripts/art/weapon.gd").build(id,{}).bake()
	var m=Carve.new()
	var ink="25344a"
	var gold="ffca39"
	var green="128682"
	match id:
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
