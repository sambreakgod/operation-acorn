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

static func equip_ammo(profile,items,id):
	var gun=Catalog.GUNS[id]
	var count=mini(gun.mag,items.get(gun.ammo,0))
	if count==0 or profile.pickup_count(id,1)==0: return 0
	var weight=Catalog.ITEMS[gun.ammo][0]
	if weight==0: return count
	# Reserve the weapon's weight before advertising any rounds.
	var room=profile.capacity(profile.bag)-Catalog.mass(profile.bag)-Catalog.ITEMS[id][0]
	return clampi(floori((room+Profile.WEIGHT_EPSILON)/weight),0,count)

static func equip(ui,entry,id):
	var r=ui.main.raid
	if ui.state!="Salvage" or not is_same(entry,r.near) or not r.forest.caches.has(entry): return
	var player=r.player
	if player.busy>0 and player.activity!="reload": return
	if id not in Catalog.GUNS or not entry.items.has(id): return
	var count=equip_ammo(r.profile,entry.items,id)
	if not r.collect_loot(entry,id,1,count):
		ui.feedback="No room. Open Bag to drop gear."
		ui.change("Salvage")
		return
	# collect_loot synchronizes the weapon slots. Loaded rounds stay in the bag.
	player.fill(id)
	player.select(id)
	r.contextual()
	ui.change("")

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
	var gun=selected in Catalog.GUNS
	var multiple=entry.items[selected]>1
	if gun:
		var rounds=equip_ammo(r.profile,entry.items,selected)
		var busy=r.player.busy>0 and r.player.activity!="reload"
		var action="Equip + ammo (%d)"%rounds if rounds else "Take + equip"
		var ready=ui.button("Finish action to equip" if busy else action,853,460,314,equip.bind(ui,entry,selected),true,46)
		ready.disabled=busy or fits_now==0
	var stack_label="Take stack (%d)"%fits_now if fits_now else "No room"
	var take=ui.button(stack_label,853,513 if gun else 462,185 if gun and multiple else 314,
		collect.bind(ui,entry,selected),not gun,42 if gun else 50)
	if multiple:
		var one=ui.button("Take one",1046 if gun else 853,513 if gun else 515,121 if gun else 314,
			collect.bind(ui,entry,selected,1),false,42)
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
	var s=ui.main.squad
	if index<0 or index>=s.state.boxes.size() or stock(s.state.boxes[index]).is_empty(): return
	ui.crate_index=index
	ui.crate_revision=[]
	ui.crate_target=-1
	ui.crate_slot=-1
	ui.crate_vitals=[s.my_unit.hp,s.my_unit.get("hurtAt",-1)]
	ui.offsets["Cratecontents"]=0
	ui.change("Crate")

static func revision(ui):
	var s=ui.main.squad
	if ui.crate_index<0 or ui.crate_index>=s.state.boxes.size(): return []
	return [stock(s.state.boxes[ui.crate_index]).duplicate(),s.my_unit.bag.duplicate(),s.arena.case_capacity(),s.my_unit.gun]

static func update_network(ui):
	var s=ui.main.squad
	var p=s.my_unit
	var current=revision(ui)
	if current.is_empty() or p.hp<=0 or p.out or p.get("boarded",false):
		ui.change("")
	elif p.hp<ui.crate_vitals[0] or p.get("hurtAt",-1)>ui.crate_vitals[1]:
		ui.change("")
		s.arena.message("Hit!   •   Crate closed")
	elif current[0].is_empty():
		ui.change("")
		if s.state.boxes[ui.crate_index].get("by",-1)!=p.id:
			s.arena.message("Another scout took the last stack")
	elif ui.crate_revision!=current:
		# A rival may have taken the selection, or a pickup changed the bag.
		ui.crate_target=-1
		ui.crate_slot=-1
		ui.refresh()

static func take_network(ui,index,token):
	if ui.state!="Crate" or index!=ui.crate_index or revision(ui)!=ui.crate_revision: return
	var s=ui.main.squad
	if s.my_unit.bag.size()>=s.arena.case_capacity():
		ui.crate_target=int(token)
		ui.crate_slot=-1
		ui.offsets["Cratefinds"]=0
		ui.refresh()
	else:
		s.bridge.command("takeCrate",index,int(token))

static func stack_id(s,token):
	return token if token is String else s.FINDS[int(token)]

static func can_replace(ui,slot):
	var s=ui.main.squad
	var bag=s.my_unit.bag
	if slot<0 or slot>=bag.size() or bag.size()!=s.arena.case_capacity(): return false
	var old=bag[slot]
	var id=stack_id(s,old)
	# Protect the local weapon even if its equip command is still in flight.
	if not (old is String) and int(old)==ui.crate_target: return false
	return id!=s.my_unit.gun and id!=s.arena.player.weapon and not ui.profile.secure.has(id)

static func choose_stack(ui,slot):
	if not can_replace(ui,slot): return
	ui.crate_slot=slot
	ui.change("Crate")

static func swap_network(ui):
	var s=ui.main.squad
	var slot=ui.crate_slot
	if ui.state!="Crate" or ui.crate_target<0 or revision(ui)!=ui.crate_revision or not can_replace(ui,slot): return
	var request=[ui.crate_target,slot,s.my_unit.bag[slot]]
	ui.crate_slot=-1
	s.bridge.command("swapCrate",ui.crate_index,JSON.stringify(request))
	ui.refresh()

static func cancel_swap(ui):
	ui.crate_target=-1
	ui.crate_slot=-1
	ui.refresh()

static func swap_page(ui,s):
	var incoming=Catalog.title(s.FINDS[ui.crate_target])
	ui.label("Take "+incoming+"   /   Choose one find to discard permanently",84,199,1100,19,ui.PAPER,ui.heavy)
	var list=ui.list_box("finds",81,244,1112,292)
	for slot in s.my_unit.bag.size():
		var old=s.my_unit.bag[slot]
		var id=stack_id(s,old)
		var amount=1 if old is String else s.AMOUNTS[int(old)]
		var allowed=can_replace(ui,slot)
		var action="Keep" if not allowed else ("Selected" if slot==ui.crate_slot else "Choose")
		ui.row(list,{},id,"%s    ×%d      /      %s"%[Catalog.title(id),amount,action],choose_stack.bind(ui,slot))
		var row=list.get_child(-1)
		row.custom_minimum_size.y=59
		row.add_theme_font_size_override("font_size",19)
		row.disabled=not allowed
		if slot==ui.crate_slot: row.add_theme_stylebox_override("normal",ui.style(Color("427441"),ui.GOLD))
	var ready=can_replace(ui,ui.crate_slot)
	var line="Held weapons and items in your secure pouch are protected."
	if ready:
		line="Discard %s   •   Take %s"%[Catalog.title(stack_id(s,s.my_unit.bag[ui.crate_slot])),incoming]
	ui.label(line,84,551,1100,19,ui.GOLD,ui.heavy)
	ui.button("Cancel swap",625,603,245,cancel_swap.bind(ui),false,57)
	ui.button("Discard and take",892,603,298,swap_network.bind(ui),true,57).disabled=not ready

static func network_page(ui):
	var s=ui.main.squad
	ui.crate_revision=revision(ui)
	if ui.crate_revision.is_empty(): return
	var box=s.state.boxes[ui.crate_index]
	ui.label("ALARM CACHE" if box.has("alarm") else "SUPPLY CRATE",84,150,600,24,ui.GOLD,ui.heavy)
	ui.label("Pack   %d / %d stacks"%[s.my_unit.bag.size(),s.arena.case_capacity()],768,153,420,21,ui.PAPER,ui.heavy,2)
	if ui.crate_target>=0:
		swap_page(ui,s)
		return
	var full=s.my_unit.bag.size()>=s.arena.case_capacity()
	ui.label("Pack full. Choose a stack, then decide what to discard." if full else "Choose each stack you want. Other players can take what remains.",84,199,1100,18,ui.FAINT)
	var list=ui.list_box("contents",81,244,1112,292)
	for token in stock(box):
		var id=s.FINDS[int(token)]
		var line=Catalog.tier(id)+"    •    "+Catalog.title(id)+"   ×%d"%s.AMOUNTS[int(token)]
		if id in Catalog.GUNS:
			var gun=Catalog.GUNS[id]
			var held=Catalog.GUNS[s.arena.player.weapon]
			var delta=gun.damage*gun.pellets-held.damage*held.pellets
			line+="    /    %+d damage per shot    •    24 %s"%[delta,Catalog.title(gun.ammo)]
		line+="     /     "+("Swap" if full else "Take")
		ui.row(list,{},id,line,take_network.bind(ui,ui.crate_index,token))
		var row=list.get_child(-1)
		row.custom_minimum_size.y=76
		row.add_theme_font_size_override("font_size",20)
	ui.label("The match stays live. Taking damage closes the crate.",84,551,1100,17,ui.FAINT)
	ui.button("Leave crate",893,603,297,ui.change.bind(""),true,57)
