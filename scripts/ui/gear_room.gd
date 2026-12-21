extends RefCounted

const TABS=["All","Weapons","Ammo","Armour","Supplies","Parts"]
const MINT=Color("69f8c0")
var tab=0

func category(id):
	if id in Catalog.GUNS: return 1
	if id in ["Cap","Cells","Seeds","Cones","Arrows","Pebbles"]: return 2
	if id in ["Helmet","Vest","Bark plate","Pack"]: return 3
	if id in Catalog.MEDS or id in ["Acorn grenade","Decoy"]: return 4
	return 5

func filter_items(ui,index):
	tab=index
	ui.offsets["Storagehome"]=0
	ui.offsets["Storageaway"]=ui.scrolls.away.scroll_vertical
	ui.feedback=""
	ui.refresh()

func action(ui,op,id=""):
	ui.feedback=ui.profile.organize(op,id)
	ui.change("Storage")

# Empty columns also accept drops. Only accept a live row from the opposite list.
func accepts(_pos,data,origin):
	return data is Dictionary and is_same(data.get("from"),origin) and origin.has(data.get("id"))

func receive(_pos,data):
	data.action.call()

func draw_page(ui):
	ui.button("Mastery",391,59,170,ui.change.bind("Mastery"),true)
	ui.button("Kit lockers",574,59,177,ui.change.bind("Lockers"))
	var d=ui.profile.data
	var load=Catalog.mass(d.kit)
	var limit=ui.profile.capacity(d.kit)
	for i in TABS.size():
		var b=ui.button(TABS[i],80+i*187,143,177,filter_items.bind(ui,i),tab==i,57)
		b.add_theme_font_size_override("font_size",19)
	ui.panel(80,217,549,317,Color("113e59"))
	ui.panel(647,217,549,317,Color("143048"))
	ui.label("SAFE STORAGE",98,232,219,20,MINT,ui.heavy)
	ui.label("Tap to pack   ›",367,234,240,17,ui.FAINT,null,2)
	ui.label("RAID KIT",666,232,136,20,ui.GOLD,ui.heavy)
	ui.label("At risk    •    %.1f / %d kg"%[load,limit],825,232,351,18,ui.PAPER,ui.heavy,2)
	var stash=ui.list_box("home",91,274,527,249)
	var kit=ui.list_box("away",658,274,527,249)
	ui.scrolls.home.set_drag_forwarding(Callable(),accepts.bind(d.kit),receive)
	ui.scrolls.away.set_drag_forwarding(Callable(),accepts.bind(d.stash),receive)
	for side in [0,1]:
		var items=d.stash if side==0 else d.kit
		var stack=stash if side==0 else kit
		for id in ui.Salvage.ordered(items):
			if side==0 and tab!=0 and category(id)!=tab: continue
			var line=Catalog.title(id)+"   ×"+str(items[id])+"   •   "+Catalog.tier(id)
			if id in Catalog.GUNS or id in Catalog.ARMOUR: line+="   R%d"%Catalog.rank(id,d.mastery)
			if side==1: line="‹   "+line
			else: line+="     ›"
			ui.row(stack,items,id,line,action.bind(ui,"pack" if side==0 else "store",id))
			var b=stack.get_child(-1)
			b.custom_minimum_size.y=58
			b.add_theme_font_size_override("font_size",16 if line.length()>39 else 18)
			b.clip_text=true
	if not stash.get_child_count():
		ui.label("No items here yet.",97,346,510,20,ui.FAINT,null,1)
		ui.label("Look for supplies at Traders.",97,395,510,18,ui.FAINT,null,1)
	if not kit.get_child_count():
		ui.label("Free starter kit ready",664,346,510,22,ui.PAPER,ui.heavy,1)
		ui.label("Your stored items stay safe.",664,391,510,18,ui.FAINT,null,1)
	ui.help=ui.label(ui.feedback if ui.feedback else "Tap left to pack, right to store. Add ammo fills up to two magazines per gun.",81,551,1115,18,ui.GOLD if ui.feedback else ui.FAINT)
	ui.button("Store all",239,606,150,action.bind(ui,"clear"))
	ui.button("Add ammo",402,606,164,action.bind(ui,"ammo"))
	ui.button("Traders",579,606,146,ui.change.bind("Trading post"))
	ui.button("Workshop",738,606,162,ui.change.bind("Workshop"))
	ui.button("Prepare raid    ›",913,606,282,ui.change.bind("Deploy"),true)
