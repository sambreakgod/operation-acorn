extends RefCounted
const Weapon=preload("res://scripts/art/weapon.gd")
const MINT=Color("c2f567")

static func draw_page(ui):
	var d=ui.profile.data
	var id=ui.preview_gun
	var base=Catalog.weapon_stats(id,{},d.skills.Combat,d.mastery)
	var fitted=Catalog.weapon_stats(id,d.kit,d.skills.Combat,d.mastery)
	ui.panel(80,145,411,431,Color("102b22"))
	ui.label("WEAPON PREVIEW",101,161,369,16,ui.FAINT,ui.heavy,1)
	ui.button("‹",96,196,57,ui.cycle_preview.bind(-1))
	ui.button("›",416,196,57,ui.cycle_preview.bind(1))
	ui.label(Catalog.title(id),155,206,260,16 if Catalog.title(id).length()>19 else 19,ui.PAPER,ui.heavy,1)
	preview(ui,id,d.kit)
	var equipped=id==ui.main.primary()
	ui.label(("Starting weapon" if equipped else "Preview only")+"   •   "+Catalog.tier(id)+"   •   Rank %d"%Catalog.rank(id,d.mastery),93,440,385,16,MINT if equipped else ui.GOLD,ui.heavy,1)
	ui.button("Craft supplies   ›",113,470,345,ui.change.bind("Crafting"),false,43)
	ui.button("Weapon blueprints   ›",113,518,345,ui.change.bind("Blueprints"),true,46)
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
		var cost=Profile.Winter.bill(d,part)
		for item in cost:
			var count=d.stash.get(item,0)
			materials.append("%s %d/%d"%[Catalog.title(item),count,cost[item]])
			if count<cost[item]: ready=false
		ui.panel(510,y,685,74,Color("285b38") if packed else Color("163e36"))
		ui.label(part+"   ×"+str(amount),526,y+7,256,20,ui.GOLD if not packed else MINT,ui.heavy)
		ui.label("   ".join(materials),526,y+40,265,15,ui.PAPER if ready else Color("ffcbac"))
		var change=roundi((rule.factor-1)*100)
		ui.label(rule.label+"   %+d%%"%change,790,y+9,189,17,ui.PAPER,ui.heavy)
		var values="%.2f%s"%[base[rule.stat],rule.unit]
		if packed: values="%.2f  ›  %.2f%s"%[base[rule.stat],fitted[rule.stat],rule.unit]
		ui.label(values,790,y+40,185,16,MINT if packed else ui.FAINT)
		ui.button("Craft",962,y+12,92,ui.modify.bind(part,"craft"),ready)
		ui.button("Remove" if packed else "Fit",1064,y+12,119,ui.modify.bind(part,"remove" if packed else "pack"),not packed and amount>0)
	ui.button("Gear room",837,606,164,ui.change.bind("Storage"))
	ui.button("Traders",1014,606,176,ui.materials_shop)
	if ui.feedback=="":
		ui.label("Craft to storage. Fit to risk a part in your next raid.",244,618,576,17,ui.PAPER)

static func plans(ui):
	var stash=ui.profile.data.stash
	ui.label("Carry a plan out in your pack. Keep it in storage to craft more copies.",84,141,1090,20,ui.PAPER,ui.heavy)
	for i in Catalog.PLANS.size():
		var id=Catalog.PLANS.keys()[i]
		var spec=Catalog.PLANS[id]
		var y=194+i*128
		var owned=stash.has(id)
		var ready=owned
		var bill=[]
		for material in spec.cost:
			var amount=stash.get(material,0)
			if amount<spec.cost[material]: ready=false
			bill.append("%s %d/%d"%[Catalog.title(material),amount,spec.cost[material]])
		ui.panel(81,y,1115,114,Color("315d35") if owned else Color("153e35"))
		var gun=Catalog.GUNS[spec.gun]
		ui.label(gun.name,103,y+17,403,21,Catalog.color(spec.gun),ui.heavy)
		ui.label("In storage" if owned else "Recover at "+spec.site,103,y+62,400,17,MINT if owned else ui.FAINT)
		ui.label("%d damage    •    %d %s"%[gun.damage,gun.mag,Catalog.title(gun.ammo)],506,y+18,463,19,ui.PAPER,ui.heavy)
		ui.label("    ".join(bill),506,y+63,474,17,MINT if ready else ui.FAINT)
		if owned:
			ui.button("Build",992,y+28,177,ui.modify.bind(id,"craft"),ready,56)
		else:
			ui.label("PLAN MISSING",991,y+43,177,16,ui.GOLD,ui.heavy,1)
	ui.button("Gear room",983,606,207,ui.change.bind("Storage"))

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
