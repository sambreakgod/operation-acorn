extends RefCounted
const Weapon=preload("res://scripts/art/weapon.gd")
const MINT=Color("66ffd1")

static func draw_page(ui):
	var d=ui.profile.data
	var id=ui.preview_gun
	var base=Catalog.weapon_stats(id,{},d.skills.Combat)
	var fitted=Catalog.weapon_stats(id,d.kit,d.skills.Combat)
	ui.panel(80,145,411,431,Color("0c2e50"))
	ui.label("WEAPON PREVIEW",101,161,369,16,ui.FAINT,ui.heavy,1)
	ui.button("‹",96,196,57,ui.cycle_preview.bind(-1))
	ui.button("›",416,196,57,ui.cycle_preview.bind(1))
	ui.label(Catalog.title(id),155,206,260,16 if Catalog.title(id).length()>19 else 19,ui.PAPER,ui.heavy,1)
	preview(ui,id,d.kit)
	var equipped=id==ui.main.primary()
	ui.label("Starting weapon" if equipped else "Preview only",93,444,385,17,MINT if equipped else ui.GOLD,ui.heavy,1)
	ui.label("Parts apply to all weapons in your pack.",92,487,389,16,ui.PAPER,null,1)
	ui.label("Pouch items are safe but inactive.",92,516,389,16,ui.FAINT,null,1)
	ui.label("PART   /   MATERIALS IN STORAGE",518,142,358,15,ui.FAINT,ui.heavy)
	ui.label("BASE    ›    FITTED",790,142,198,15,ui.FAINT,ui.heavy)
	for i in Catalog.PARTS.size():
		var part=Catalog.PARTS.keys()[i]
		var rule=Catalog.PARTS[part]
		var y=180+i*81
		var packed=d.kit.has(part)
		var amount=d.stash.get(part,0)
		var materials=[]
		var ready=true
		for item in rule.cost:
			var count=d.stash.get(item,0)
			materials.append("%s %d/%d"%[item,count,rule.cost[item]])
			if count<rule.cost[item]: ready=false
		ui.panel(510,y,685,74,Color("135a69") if packed else Color("154869"))
		ui.label(part+"   ×"+str(amount),526,y+7,256,20,ui.GOLD if not packed else MINT,ui.heavy)
		ui.label("   ".join(materials),526,y+40,265,15,ui.PAPER if ready else Color("ffcbac"))
		var change=roundi((rule.factor-1)*100)
		ui.label(rule.label+"   %+d%%"%change,790,y+9,189,17,ui.PAPER,ui.heavy)
		var values="%.2f%s"%[base[rule.stat],rule.unit]
		if packed: values="%.2f  ›  %.2f%s"%[base[rule.stat],fitted[rule.stat],rule.unit]
		ui.label(values,790,y+40,185,16,MINT if packed else ui.FAINT)
		ui.button("Craft",962,y+12,92,ui.modify.bind(part,"craft"),ready)
		ui.button("Remove" if packed else "Fit",1064,y+12,119,ui.modify.bind(part,"remove" if packed else "pack"),not packed and amount>0)
	ui.button("Loadout",837,606,164,ui.change.bind("Storage"))
	ui.button("Traders",1014,606,176,ui.materials_shop)
	if ui.feedback=="":
		ui.label("Craft to storage. Fit to risk a part in your next raid.",244,618,576,17,ui.PAPER)

static func preview(ui,id,kit):
	var pane=SubViewportContainer.new()
	ui.place(pane,97,254,376,182)
	pane.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var viewport=SubViewport.new()
	viewport.own_world_3d=true
	viewport.transparent_bg=true
	viewport.size=Vector2i(376,182)
	pane.add_child(viewport)
	var mesh=Weapon.build(id,kit).attach(viewport)
	var bounds=mesh.get_aabb()
	mesh.rotation=Vector3(.08,1.24,-.14)
	mesh.position=-(mesh.basis*bounds.get_center())
	var camera=Camera3D.new()
	viewport.add_child(camera)
	camera.position.z=3
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=maxf(bounds.size.y+.25,bounds.size.z*.68)
	camera.current=true
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e6ecff")
	env.ambient_light_energy=.8
	camera.environment=env
	var lamp=DirectionalLight3D.new()
	viewport.add_child(lamp)
	lamp.rotation_degrees=Vector3(-35,-35,0)
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
