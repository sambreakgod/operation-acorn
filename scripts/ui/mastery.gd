extends RefCounted

const MINT=Color("67ffce")
const PAGES=["Weapons","Armour","Charms"]

static func show(ui,page):
	ui.mastery_page=page
	ui.change("Mastery")

static func draw_page(ui):
	var page=ui.mastery_page
	var d=ui.profile.data
	for i in 3:
		ui.button(PAGES[i],81+i*375,139,362,show.bind(ui,i),page==i,50)
	var notes=[
		"Extract to bank weapon kills. Ranks permanently improve every copy, even after a loss.",
		"Extract wearing a helmet or vest to improve that type. Each successful raid counts once.",
		"Carry charms in your field pack to activate them. Copies of the same charm do not stack."]
	ui.label(notes[page],84,204,1110,19,ui.PAPER,ui.heavy)
	if page==2:
		for i in Catalog.CHARMS.size():
			var id=Catalog.CHARMS.keys()[i]
			var y=252+i*109
			ui.panel(82,y,1110,99,Color("103050"))
			ui.panel(82,y,7,99,Catalog.color(id))
			ui.label(Catalog.tier(id).to_upper(),110,y+14,233,16,Catalog.color(id),ui.heavy)
			ui.label(id,110,y+44,260,22,ui.PAPER,ui.heavy)
			ui.label(Catalog.ITEMS[id][3],375,y+15,590,20,ui.PAPER,ui.heavy)
			ui.label("Find it   /   "+Catalog.CHARMS[id],375,y+49,530,18,ui.FAINT)
			ui.label("%d stored"%d.stash.get(id,0),956,y+16,207,17,ui.FAINT,null,2)
			ui.label("%d packed"%d.kit.get(id,0),956,y+49,207,18,MINT,ui.heavy,2)
		return
	var ids=Catalog.GUNS.keys() if page==0 else Catalog.ARMOUR
	for i in ids.size():
		var id=ids[i]
		var x=82+(i%2)*564
		var y=248+(i/2)*48
		var rank=Catalog.rank(id,d.mastery)
		var goals=Catalog.goals(id)
		var value=d.mastery.get(id,0)
		var next=goals[mini(rank,2)]
		ui.panel(x,y,548,43,Color("174e65") if rank else Color("103050"))
		ui.label(Catalog.title(id),x+12,y+8,239,17,Catalog.color(id),ui.heavy)
		for j in 3:
			var start=0 if j==0 else goals[j-1]
			var frac=clampf(float(value-start)/(goals[j]-start),0,1)
			ui.panel(x+253+j*32,y+17,28,9,Color("275578"))
			if frac>0: ui.panel(x+253+j*32,y+17,28*frac,9,MINT)
		ui.label("Rank %d"%rank,x+359,y+10,90,16,MINT,ui.heavy)
		ui.label("MAX" if rank==3 else "%d / %d"%[value,next],x+442,y+10,93,16,ui.GOLD,ui.heavy,2)
	if page==1:
		ui.label("2, 5 and 10 extractions    /    Each rank adds 2 helmet armour or 4 vest armour.",85,321,1110,20,ui.GOLD,ui.heavy)
		ui.label("RARITY GUIDE",85,406,500,18,ui.FAINT,ui.heavy)
		for i in Catalog.TIERS.size():
			ui.label("◆   "+Catalog.TIERS[i],85+i*219,452,215,22,Color(Catalog.COLORS[i]),ui.heavy)
		ui.label("Loot beams show the highest rarity in the cache. Ranks improve stats without changing rarity.",85,522,1100,18,ui.PAPER)
	else:
		ui.label("3 kills   −10% recoil               8 kills   −10% reload time               18 kills   +10% damage",85,551,1115,19,ui.GOLD,ui.heavy,1)
