extends RefCounted

static func ordered(items):
	var ids=items.keys()
	ids.sort_custom(func(a,b):
		var delta=Catalog.ITEMS[a][2]-Catalog.ITEMS[b][2]
		return delta>0 if delta else str(Catalog.title(a))<str(Catalog.title(b)))
	return ids

static func inspect_loot(ui):
	var raid=ui.main.raid
	raid.contextual()
	if not raid.near: return
	raid.near.manual=true
	ui.offsets["Salvagecontents"]=0
	ui.main.sfx.play("zip")
	ui.change("Salvage")

static func collect(ui,entry,id):
	var r=ui.main.raid
	if not is_same(entry,r.near) or not r.forest.caches.has(entry): return
	var count=entry.items.get(id,0)
	if not r.take_all(entry,r.profile.bag,id):
		ui.feedback="No room. Open Bag to drop gear."
	else:
		r.player.sync()
		ui.main.sfx.play("loot")
		if entry.items.is_empty():
			r.contextual()
			ui.change("Pack")
			return
		ui.feedback="Taken what fits" if id=="" else "%s ×%d taken"%[Catalog.title(id),count-entry.items.get(id,0)]
	ui.change("Salvage")

static func page(ui):
	var r=ui.main.raid
	var entry=r.near
	if not entry: return
	var bag=r.profile.bag
	ui.label(entry.place.to_upper(),84,150,688,23,ui.GOLD,ui.heavy)
	ui.label("%.1f / %d kg"%[Catalog.mass(bag),r.profile.capacity(bag)],836,150,350,21,ui.PAPER,ui.heavy,2)
	ui.label("Tap to take a stack. Closing leaves the other items here.",84,194,950,18,ui.FAINT)
	var list=ui.list_box("contents",81,242,1112,263)
	for id in ordered(entry.items):
		var count=entry.items[id]
		var fits=r.profile.pickup_count(id,count)
		var line=Catalog.title(id)+"   ×%d     •     %.2f kg     /     "%[count,count*Catalog.ITEMS[id][0]]
		line+=("Take %d"%fits if fits else "No room")
		ui.row(list,entry.items,id,line,collect.bind(ui,entry,id))
		var row=list.get_child(-1)
		row.custom_minimum_size.y=60
		row.add_theme_font_size_override("font_size",19)
		row.disabled=fits==0
	ui.help=ui.label("Rarest first    •    Take all fits the backpack before other gear.",84,536,1108,17,ui.FAINT)
	ui.button("Take all that fits",908,603,282,collect.bind(ui,entry,""),true,57)
