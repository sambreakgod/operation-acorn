extends SceneTree

var checks=0
var failed=0

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(ok,line):
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",line)

func run():
	var p=Profile.new()
	p.path="user://ranks-test.json"
	var raw=p.data.duplicate(true)
	raw.erase("mastery")
	check(p.validated(raw) and raw.mastery.is_empty(),"legacy profile")
	for bad in [{"Sling":19},{"Vest":11},{"Seeds":1},{"Rifle":-1},{"Pistol":1.2},false]:
		raw.mastery=bad
		check(not p.validated(raw),"reject invalid record")
	for id in Catalog.GUNS:
		var base=Catalog.weapon_stats(id,{},0)
		var rank1=Catalog.weapon_stats(id,{},0,{id:3})
		var rank2=Catalog.weapon_stats(id,{},0,{id:8})
		var rank3=Catalog.weapon_stats(id,{},0,{id:18})
		check(is_equal_approx(base.kick*.9,rank1.kick) and base.reload==rank1.reload,id+" recoil")
		check(is_equal_approx(base.reload*.9,rank2.reload) and base.damage==rank2.damage,id+" reload")
		check(is_equal_approx(base.damage*1.1,rank3.damage) and Catalog.GUNS[id].damage==base.damage,id+" damage")
	p.deploy()
	p.weapon_kill("Pistol")
	p.finish("Abandoned",1)
	check(p.data.mastery.is_empty(),"no progress on failure")
	p.deploy(0)
	p.weapon_kill("Rifle")
	p.finish("Extracted",3)
	check(p.data.mastery.is_empty(),"loan kit excluded")
	for i in 11:
		p.data.kit={"Helmet":2,"Vest":1}
		p.deploy()
		for k in 3: p.weapon_kill("Pistol")
		check(p.finish("Extracted",1),"save")
		check(p.data.mastery.Helmet==mini(10,i+1),"duplicate helmets count once")
	check(p.data.mastery.Pistol==18 and p.data.mastery.Vest==10,"caps")
	var loaded=Profile.new()
	loaded.path=p.path
	check(loaded.restore() and loaded.data.mastery==p.data.mastery,"reload")
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.profile=loaded
	var ui=g.menus
	ui.profile=loaded
	ui.change("Storage")
	for button in ui.frame.get_children():
		if button is Button and button.text=="Mastery": button.pressed.emit()
	check(ui.state=="Mastery","gear room")
	for tab in 3:
		ui.mastery_page=tab
		ui.refresh()
	g.back()
	check(ui.state=="Storage","back")
	loaded.data.kit={"Helmet":1,"Vest":1,"Queen heart":2,"Hunter fang":2,"Pistol":1,"Seeds":30}
	g.deploy()
	g.set_physics_process(false)
	var r=g.raid
	var scout=r.player
	check(scout.armor==83,"ranked armour")
	scout.hp=42
	var foe=r.spawn("Ant",scout.position+Vector3.FORWARD*3)
	r.damage(foe,100,scout.position,true,false,"Sling")
	check(loaded.report.tallies=={"Sling":1},"credit weapon that fired")
	check(scout.hp==48,"fang once per kill")
	for charm in Catalog.CHARMS:
		r.forest.cache(scout.position,{charm:1},"Test",true)
		var drop=r.forest.caches.back()
		check(drop.featured==charm and drop.tier==Catalog.ITEMS[charm][2] and drop.preview.mesh.get_surface_count()==1,"charm appearance")
	scout.hurt(999,Vector3.ZERO,"Venom")
	check(scout.hp==1 and scout.heart_used and not scout.effects.has("Venom"),"heart rescues once")
	scout.hurt(999,Vector3.ZERO)
	check(scout.hp==0,"no duplicate heart rescue")
	print(checks," checks / ",failed," failed")
	g.queue_free()
	await process_frame
	quit(failed)
