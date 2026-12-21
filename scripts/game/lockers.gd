extends RefCounted

const COST=[0,80,160]
const THEMES={"Clover":"23c199","Sunset":"ff733a","Bluebell":"7978ff"}

static func validate(raw):
	if not raw.has("lockers"): raw.lockers=[{}]
	if not raw.has("trim"): raw.trim="Clover"
	if not raw.lockers is Array or raw.lockers.size()<1 or raw.lockers.size()>COST.size() or not raw.trim is String or not THEMES.has(raw.trim): return false
	for locker in raw.lockers:
		if not locker is Dictionary: return false
		for id in locker:
			if not Catalog.ITEMS.has(id) or Catalog.ITEMS[id][1]==0: return false
			var n=locker[id]
			if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or n<=0 or n!=floor(n) or n>=1000000000: return false
			locker[id]=int(n)
	return true

static func change(profile,op,index):
	if profile.active: return "Return to the deck first"
	var d=profile.data
	var before=d.duplicate(true)
	var message=""
	var count=d.lockers.size()
	match op:
		"paint":
			if index<0 or index>=THEMES.size(): return "Unknown colour"
			d.trim=THEMES.keys()[index]
			message="Deck trim   •   "+d.trim
		"expand":
			if count>=COST.size() or index!=count: return "Locker unavailable"
			if d.coins<COST[index]: return "Earn more acorns"
			d.coins-=COST[index]
			d.lockers.append({})
			message="Locker %d built"%(index+1)
		"swap","empty":
			if index<0 or index>=count: return "Locker unavailable"
			var kit=d.lockers[index]
			if op=="empty":
				for id in kit: Catalog.add(d.stash,id,kit[id])
				d.lockers[index]={}
				message="Returned to safe storage"
			else:
				if Catalog.mass(kit)>profile.capacity(kit)+profile.WEIGHT_EPSILON: return "Too heavy for this species. Unpack into storage."
				d.lockers[index]=d.kit
				d.kit=kit
				message="Raid kit exchanged with locker %d"%(index+1)
		_: return "Unknown operation"
	if profile.save(): return message
	profile.data=before
	return "Save failed. No changes made."

static func summary(kit):
	if kit.is_empty(): return "Empty"
	var list=[]
	for id in kit:
		if id in Catalog.GUNS: list.push_front(Catalog.title(id))
		else: list.append(Catalog.title(id)+" ×"+str(kit[id]))
	var text="  •  ".join(list.slice(0,2))
	if list.size()>2: text+="  +%d more"%(list.size()-2)
	return text

static func act(ui,op,index):
	ui.feedback=change(ui.profile,op,index)
	ui.change("Lockers")

static func page(ui):
	var d=ui.profile.data
	ui.label("RAID KIT     "+summary(d.kit),87,145,1110,20,ui.GOLD,ui.heavy)
	ui.label("Swap moves both kits. Unpack sends a locker’s contents to safe storage.",87,181,1110,17,ui.FAINT)
	for i in COST.size():
		var y=222+86*i
		ui.panel(84,y,1110,76,Color("143957"))
		ui.label("0"+str(i+1),105,y+21,57,23,Color("61efcd"),ui.heavy)
		if i<d.lockers.size():
			var kit=d.lockers[i]
			ui.label(summary(kit),172,y+24,630,18,ui.PAPER).clip_text=true
			if not kit.is_empty(): ui.button("Unpack",818,y+12,152,act.bind(ui,"empty",i))
			if not kit.is_empty() or not d.kit.is_empty():
				var caption="Store kit" if kit.is_empty() else ("Equip" if d.kit.is_empty() else "Swap kits")
				ui.button(caption,983,y+12,191,act.bind(ui,"swap",i),true)
		elif i==d.lockers.size():
			ui.label("Extra kit locker",172,y+24,450,18)
			ui.button("Build   •   %d acorns"%COST[i],890,y+12,284,act.bind(ui,"expand",i))
		else: ui.label("Build locker 02 first",172,y+24,630,18,ui.FAINT)
	ui.label("DECK TRIM",87,515,206,20,ui.GOLD,ui.heavy)
	for i in THEMES.size():
		var key=THEMES.keys()[i]
		ui.button(key,290+i*208,505,195,act.bind(ui,"paint",i),d.trim==key,57)
	ui.button("Walk deck",953,605,233,ui.change.bind("Walk"))
