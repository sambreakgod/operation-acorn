extends SceneTree

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	seed(171)
	var fresh=Profile.new()
	fresh.path="user://automation.json"
	fresh.data.easy=true
	fresh.save()
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.menus.change("Extraction")
	game.deploy()
	game.set_physics_process(false)
	var r=game.raid
	var entry
	for cache in r.forest.caches:
		if cache.place=="Forward supply":
			entry=cache
			break
	assert(entry)
	entry.items={"Scatter":1,"Cones":12}
	r.player.position=entry.object.position+Vector3(0,.3,1.1)
	r.player.velocity=Vector3.ZERO
	await physics_frame
	r.contextual()
	assert(is_same(r.near,entry))
	assert(not r.auto_pickup())
	var before=r.profile.bag.duplicate(true)
	r.interact()
	assert(game.menus.state=="Salvage" and r.profile.bag==before)
	game.menus.Salvage.collect(game.menus,entry,"Cones",1)
	assert(entry.items=={"Scatter":1,"Cones":11})
	assert(r.profile.bag.get("Cones",0)==before.get("Cones",0)+1)
	assert(not r.profile.bag.has("Scatter"))
	assert(r.navigation().get("kind")!="loot")
	game.back()
	assert(game.menus.state=="" and entry.items.has("Scatter"))
	entry.items.merge({"Rifle":2,"Seeds":40})
	var salvage=game.menus.Salvage
	assert(salvage.equip_ammo(r.profile,entry.items,"Rifle")==Catalog.GUNS.Rifle.mag)
	# After the existing shell and a 3 kg rifle, exactly 0.09 kg is free.
	r.profile.bag.Acorns=1238
	assert(salvage.equip_ammo(r.profile,entry.items,"Rifle")==3)
	r.interact()
	var buttons=game.menus.frame.find_children("*","Button",true,false)
	var ready=buttons.filter(func(btn): return btn.text=="Equip + ammo (3)")
	assert(ready.size()==1 and not ready[0].disabled)
	r.player.busy=.5
	r.player.activity="plating"
	salvage.equip(game.menus,entry,"Rifle")
	assert(game.menus.state=="Salvage" and not r.profile.bag.has("Rifle"))
	assert(entry.items.Seeds==40 and entry.items.Rifle==2)
	r.player.activity="reload"
	ready[0].pressed.emit()
	assert(game.menus.state=="" and r.player.weapon=="Rifle" and r.player.busy==0)
	assert(r.profile.bag.Rifle==1 and r.profile.bag.Seeds==3 and r.player.loaded.Rifle==3)
	assert(entry.items=={"Scatter":1,"Cones":11,"Rifle":1,"Seeds":37})
	assert(Catalog.mass(r.profile.bag)<=r.profile.capacity(r.profile.bag)+Profile.WEIGHT_EPSILON)
	print("PASS explicit equip, busy guard, weight limit, matching ammo and partial crate route")
	r.profile.bag.erase("Acorns")
	r.interact()
	salvage.collect(game.menus,entry,"Rifle")
	salvage.collect(game.menus,entry,"Seeds")
	salvage.collect(game.menus,entry,"Scatter")
	assert(r.profile.bag.has("Scatter") and entry.items=={"Cones":11})
	salvage.collect(game.menus,entry,"Cones")
	assert(not r.forest.caches.has(entry) and game.menus.state=="")
	print("PASS crate inspection, selective stack counts, leave and revisit in Easy mode")
	check_live_crate(game)
	game.queue_free()
	await process_frame
	quit()

# Drive the real Crate screen with deterministic host snapshots and record
# outgoing commands without requiring WebRTC in the headless scene.
class FieldStub:
	var field=true
	var riding=false
	var player={"weapon":"Pistol","dodge":.25}
	var sent=[]
	var toast=""
	var last_dodge=-1.0
	func pauseSolo(_value): pass
	func send_pose(): last_dodge=player.dodge
	func case_capacity(): return 10
	func command(action,index,data): sent.append([action,index,data])
	func message(line): toast=line

func check_live_crate(game):
	var solo=game.raid
	var s=game.squad
	var ui=game.menus
	var stub=FieldStub.new()
	var box={"item":7,"stock":[7,2],"taken":false}
	var p={"id":1,"hp":100,"gun":"Pistol","out":false,"bag":["Amber",12,0,0,0,0,0,0,0,0]}
	s.state={"field":true,"boxes":[box]}
	s.my_unit=p
	s.arena=stub
	s.bridge=stub
	game.raid=stub
	game.match_active=true
	ui.Salvage.inspect_network(ui,0)
	assert(ui.state=="Crate" and stub.last_dodge==0)
	ui.Salvage.take_network(ui,0,7)
	assert(ui.crate_target==7 and not ui.Salvage.can_replace(ui,1))
	ui.Salvage.choose_stack(ui,0)
	assert(stub.sent.is_empty())
	ui.Salvage.swap_network(ui)
	assert(stub.sent.size()==1 and stub.sent[0][0]=="swapCrate")
	assert(JSON.parse_string(stub.sent[0][2])==[7.0,0.0,"Amber"])
	assert(p.bag[0]=="Amber")
	box.stock=[2]
	box.item=2
	p.bag[0]=7
	ui.Salvage.update_network(ui)
	assert(ui.state=="Crate" and ui.crate_target==-1)
	p.hurtAt=8
	ui.Salvage.update_network(ui)
	assert(ui.state=="" and stub.toast.contains("Hit"))
	ui.Salvage.inspect_network(ui,0)
	box.taken=true
	box.by=2
	box.stock=[]
	ui.Salvage.update_network(ui)
	assert(ui.state=="" and stub.toast.contains("last stack"))
	game.match_active=false
	game.raid=solo
	s.arena=null
	s.bridge=null
	s.my_unit=null
	s.state={}
	print("PASS live crate dodge reset, explicit swap, held gun protection, hit and rival close")
