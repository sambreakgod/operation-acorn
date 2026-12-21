extends RefCounted

const MINT=Color("bbed5c")
const PEACH=Color("ffb49b")
var origin="Treehouse"
var group="Medicine"
var selected="Energy nut"
var amount=1

func choose(ui,category,id):
	group=category
	selected=id
	amount=1
	ui.feedback=""
	ui.refresh()

func adjust(ui,n):
	amount=clampi(n,1,10)
	ui.feedback=""
	ui.refresh()

func make(ui,pack_now):
	var error=ui.profile.craft(group,selected,amount,pack_now)
	ui.feedback=error
	if error=="":
		var n=Catalog.RECIPES[group][selected][0]*amount
		ui.feedback="Crafted %d × %s   •   %s"%[n,Catalog.title(selected),"Packed for raid" if pack_now else "In storage"]
		ui.main.sfx.play("loot")
		amount=1
	ui.refresh()

func available(recipe,stash):
	var n=10
	for id in recipe[1]:
		n=mini(n,floori(float(stash.get(id,0))/recipe[1][id]))
	return n

func draw_page(ui):
	var data=ui.profile.data
	var stash=data.stash
	var recipes=Catalog.RECIPES[group]
	var spec=recipes[selected]
	for i in Catalog.RECIPES.size():
		var tab=Catalog.RECIPES.keys()[i]
		ui.button(tab,82+i*375,143,361,choose.bind(ui,tab,Catalog.RECIPES[tab].keys()[0]),tab==group,53)
	for i in recipes.size():
		var id=recipes.keys()[i]
		var y=217+i*91
		var ready=available(recipes[id],stash)
		ui.panel(82,y,357,81,Color("446a2f") if id==selected else Color("19493c"))
		var btn=ItemButton.new()
		btn.item=id
		# Recipe rows are buttons, never inventory drag sources.
		btn.set_drag_forwarding(func(_p): return null,Callable(),Callable())
		ui.configure(btn,"     "+Catalog.title(id),choose.bind(ui,group,id),id==selected)
		ui.place(btn,91,y+12,219,57)
		ui.label("Ready" if ready else "Missing",314,y+27,118,16,MINT if ready else PEACH,ui.heavy,1)
	ui.panel(460,217,732,354,Color("081f1b"))
	ui.label("%s   ×%d"%[Catalog.title(selected),amount*spec[0]],482,232,419,26,ui.GOLD,ui.heavy)
	ui.label("%d stored   /   %d packed"%[stash.get(selected,0),data.kit.get(selected,0)],890,240,279,17,ui.FAINT,ui.heavy,2)
	ui.label(Catalog.ITEMS[selected][3],483,277,685,18,ui.PAPER)
	ui.label("MATERIAL",483,323,195,15,ui.FAINT,ui.heavy)
	ui.label("HAVE / NEED",670,323,144,15,ui.FAINT,ui.heavy)
	ui.label("WHERE TO FIND IT",813,323,350,15,ui.FAINT,ui.heavy)
	for i in spec[1].size():
		var id=spec[1].keys()[i]
		var need=spec[1][id]*amount
		var have=stash.get(id,0)
		var y=352+i*35
		ui.label(Catalog.title(id),483,y,182,17,ui.PAPER,ui.heavy)
		ui.label("%d / %d"%[have,need],670,y,139,18,MINT if have>=need else PEACH,ui.heavy)
		ui.label(Catalog.SOURCES[id],813,y,366,16,ui.PAPER)
	var limit=available(spec,stash)
	ui.label("Batches",483,475,98,18,ui.FAINT,ui.heavy)
	ui.button("−",577,463,62,adjust.bind(ui,amount-1)).disabled=amount<=1
	ui.label(str(amount),640,472,51,20,ui.PAPER,ui.heavy,1)
	ui.button("+",692,463,62,adjust.bind(ui,amount+1)).disabled=amount>=maxi(1,limit)
	ui.button("Max",766,463,88,adjust.bind(ui,limit)).disabled=limit<1
	ui.label("Uses storage only",870,475,295,17,ui.FAINT,ui.heavy,2)
	ui.label("Extract materials from normal raids. Story supplies stay in the field.",483,527,695,16,ui.FAINT)
	ui.button("Craft to storage",688,604,226,make.bind(ui,false),limit>=amount,54).disabled=limit<amount
	ui.button("Craft & pack",927,604,264,make.bind(ui,true),false,54).disabled=limit<amount
	if ui.feedback=="": ui.label("Pack limit   %.1f / %d kg"%[Catalog.mass(data.kit),ui.profile.capacity(data.kit)],252,617,411,17,ui.FAINT)
