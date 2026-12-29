extends RefCounted

static func ordered(items):
	var ids=items.keys()
	ids.sort_custom(func(a,b):
		var delta=Catalog.ITEMS[a][2]-Catalog.ITEMS[b][2]
		return delta>0 if delta else str(Catalog.title(a))<str(Catalog.title(b)))
	return ids

static func value(items):
	var total=0
	for id in items:
		var price=Catalog.ITEMS[id][1]
		if price>0: total+=maxi(1,int(price*.5))*items[id]
	return total

static func toggle(ui):
	ui.inspecting=not ui.inspecting
	ui.change("Salvage")

static func select_item(ui,id):
	ui.inspected=id
	ui.change("Salvage")

static func inspect_loot(ui):
	var raid=ui.main.raid
	raid.contextual()
	if not raid.near: return
	raid.near.manual=true
	raid.forest.displays.open_chest(raid.near)
	ui.salvage_origin="Pack" if ui.state=="Pack" else ""
	ui.inspecting=true
	ui.inspected=""
	ui.offsets["Salvagecontents"]=0
	ui.main.sfx.play("zip")
	ui.change("Salvage")

static func collect(ui,entry,id,limit=-1):
	var r=ui.main.raid
	if not is_same(entry,r.near) or not r.forest.caches.has(entry): return
	var count=entry.items.get(id,0)
	if not r.collect_loot(entry,id,limit):
		ui.feedback="No room. Open Bag to drop gear."
	else:
		if entry.items.is_empty():
			r.contextual()
			ui.change(ui.salvage_origin)
			return
		ui.feedback="Taken what fits" if id=="" else "%s ×%d taken"%[Catalog.title(id),count-entry.items.get(id,0)]
	ui.change("Salvage")

static func page(ui):
	var r=ui.main.raid
	var entry=r.near
	if not entry or entry.items.is_empty():
		ui.label("Crate empty",84,180,600,24,ui.GOLD)
		return
	var bag=r.profile.bag
	ui.label(entry.place.to_upper(),84,150,440,23,ui.GOLD,ui.heavy)
	ui.label("%.1f / %d kg"%[Catalog.mass(bag),r.profile.capacity(bag)],516,153,273,21,ui.PAPER,ui.heavy,2)
	var ids=ordered(entry.items)
	if ui.inspected not in ids: ui.inspected=ids.front()
	var selected=ui.inspected
	var fits_now=r.profile.pickup_count(selected,entry.items[selected])
	ui.label(("Tap to inspect" if ui.inspecting else "Tap to take")+"    /    Rarest first    /    Total value   %d acorns"%value(entry.items),84,194,740,18,ui.FAINT)
	ui.panel(824,224,372,338,Color("113129"))
	preload("res://scripts/ui/turntable.gd").show_item(ui,selected)
	ui.label(Catalog.tier(selected)+"   •   "+Catalog.title(selected),838,390,344,16,Catalog.color(selected),ui.heavy,1).clip_text=true
	ui.label("×%d    /    %d acorns"%[entry.items[selected],value({selected:entry.items[selected]})],833,425,350,17,ui.PAPER,null,1)
	var take=ui.button("Take stack (%d)"%fits_now if fits_now else "No room",853,462,314,collect.bind(ui,entry,selected),true)
	if entry.items[selected]>1:
		var one=ui.button("Take one",853,515,314,collect.bind(ui,entry,selected,1),false,42)
		one.disabled=fits_now==0
	take.disabled=fits_now==0
	var list=ui.list_box("contents",81,234,720,291)
	for id in ids:
		var count=entry.items[id]
		var fits=r.profile.pickup_count(id,count)
		var line=Catalog.title(id)+"   ×%d     •     %.2f kg     /     "%[count,count*Catalog.ITEMS[id][0]]
		line+=("Selected" if selected==id else "Inspect") if ui.inspecting else ("Take %d"%fits if fits else "No room")
		ui.row(list,entry.items,id,line,select_item.bind(ui,id) if ui.inspecting else collect.bind(ui,entry,id))
		var row=list.get_child(-1)
		row.custom_minimum_size.y=60
		row.add_theme_font_size_override("font_size",19)
		row.disabled=fits==0 and not ui.inspecting
		if ui.inspecting and selected==id: row.add_theme_stylebox_override("normal",ui.style(Color("427441"),ui.GOLD))
	ui.button("Quick pickup" if ui.inspecting else "Inspect items",838,151,344,toggle.bind(ui))
	ui.help=ui.label(ui.description(selected),84,566,1108,17,ui.FAINT)
	ui.button("Take all that fits",908,603,282,collect.bind(ui,entry,""),true,57)


# Field snapshots own crate contents. No local gear is awarded until the
# host confirms a specific stack; another scout can take it first.
static func stock(box):
	if box.taken: return []
	return box.get("stock",[box.item])

static func inspect_network(ui,index):
	ui.crate_index=index
	ui.crate_revision=[]
	ui.offsets["Cratecontents"]=0
	ui.change("Crate")

static func revision(ui):
	var s=ui.main.squad
	if ui.crate_index<0 or ui.crate_index>=s.state.boxes.size(): return []
	return [stock(s.state.boxes[ui.crate_index]).duplicate(),s.my_unit.bag.size(),s.arena.case_capacity()]

static func take_network(ui,index,token):
	if ui.state!="Crate" or index!=ui.crate_index: return
	ui.main.squad.bridge.command("takeCrate",index,int(token))

static func network_page(ui):
	var s=ui.main.squad
	ui.crate_revision=revision(ui)
	if ui.crate_revision.is_empty(): return
	var box=s.state.boxes[ui.crate_index]
	var items=stock(box)
	ui.label("ALARM CACHE" if box.has("alarm") else "SUPPLY CRATE",84,150,600,24,ui.GOLD,ui.heavy)
	ui.label("Pack   %d / %d stacks"%[s.my_unit.bag.size(),s.arena.case_capacity()],768,153,420,21,ui.PAPER,ui.heavy,2)
	ui.label("Choose each stack you want. Other players can take what remains.",84,199,1100,18,ui.FAINT)
	var list=ui.list_box("contents",81,244,1112,292)
	var full=s.my_unit.bag.size()>=s.arena.case_capacity()
	for token in items:
		var id=s.FINDS[int(token)]
		ui.row(list,{},id,Catalog.tier(id)+"    •    "+Catalog.title(id)+"   ×%d"%s.AMOUNTS[int(token)]+"     /     "+("Pack full" if full else "Take"),take_network.bind(ui,ui.crate_index,token))
		var row=list.get_child(-1)
		row.custom_minimum_size.y=76
		row.add_theme_font_size_override("font_size",21)
		row.disabled=full
	if items.is_empty(): ui.label("Crate empty",92,278,800,28,ui.GOLD)
	if full and not items.is_empty(): ui.label("Pack full",92,551,600,20,ui.GOLD)
	else: ui.label("The match continues while you loot. Keep an eye on the Swarm.",84,551,1100,17,ui.FAINT)
	ui.button("Leave crate",893,603,297,ui.change.bind(""),true,57)
