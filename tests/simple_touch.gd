extends SceneTree
var errors=0

func check(ok,label):
	if ok: print("PASS ",label)
	else:
		printerr("FAIL ",label)
		errors+=1

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	start.call_deferred()

func touch(pad,index,point,pressed=true):
	var event=InputEventScreenTouch.new()
	event.index=index
	event.position=point
	event.pressed=pressed
	pad.handle(event,1280)

func start():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	var pad=game.controls
	pad.mobile=true
	game.deploy()
	var hud=game.hud
	var player=game.raid.player
	hud.layout=TouchLayout.new()
	hud.layout.path="user://simple-regression.cfg"
	game.raid.prompt=""
	hud.prepare_touch()
	check(pad.buttons.size()==7 and pad.buttons.has_all(["map","pause","bag","more","aim","fire","jump"]),"six buttons and minimap")
	touch(pad,0,pad.rest-Vector2(0,92))
	touch(pad,1,pad.buttons.more)
	touch(pad,1,pad.buttons.more,false)
	hud.prepare_touch()
	check(pad.buttons.has_all(["camera","crouch","dodge","reload","strike"]) and pad.sample(.016).move.y<-.9,"expand while running")
	touch(pad,1,pad.buttons.more)
	touch(pad,1,pad.buttons.more,false)
	hud.prepare_touch()
	check(not pad.buttons.has("camera") and pad.stick.y<-.9,"collapse while running")
	pad.reset()
	player.hp-=10
	game.raid.prompt="Loot"
	player.climbing=true
	hud.prepare_touch()
	check(pad.buttons.has_all(["heal","use","crouch"]),"context actions")
	for item in Catalog.MEDS: game.raid.profile.bag.erase(item)
	hud.prepare_touch()
	check(not pad.buttons.has("heal"),"hide unavailable medicine")
	player.climbing=false
	var bag=game.raid.profile.bag
	bag.Antidote=1
	hud.prepare_touch()
	check(not pad.buttons.has("heal"),"save antidote without venom or web")
	bag.Dressing=1
	bag.Medkit=1
	check(player.quick_medicine()=="Dressing" and player.medicine_preview("Dressing")=="+10 HP","preview capped healing")
	player.hp=25
	check(player.quick_medicine()=="Medkit","large wounds prefer medkit")
	player.effects.Web=5
	check(player.quick_medicine()=="Antidote","web treatment takes priority")
	player.effects.clear()
	hud.prepare_touch()
	touch(pad,1,pad.buttons.heal)
	touch(pad,1,pad.buttons.heal,false)
	player.tick(.016,pad.sample(.016))
	check(player.activity=="heal" and player.med=="Medkit" and bag.Medkit==1,"tap starts previewed treatment")
	player.hp=player.traits[4]
	player.busy=0
	player.complete_action()
	check(bag.Medkit==1 and player.activity=="","natural recovery saves quick medicine")
	player.effects.Bleed=3
	check(player.quick_medicine()=="Dressing" and player.medicine_preview("Dressing")=="CURE","bleed at full health")
	player.effects.clear()
	check(player.quick_medicine()=="","full health has no shortcut")
	pad.reset()
	touch(pad,1,hud.inset+Vector2(120,118))
	check(pad.sample(.016).has("map"),"tap compass")
	pad.reset()
	player.loaded[player.weapon]=0
	game._physics_process(.016)
	check(player.activity=="reload" and player.busy>0,"reload on empty")
	hud.layout.saved={"jump":Vector2(-1,0)}
	game.menus.change("Paused")
	game.menus.toggle_touch()
	game.back()
	hud.prepare_touch()
	check(pad.buttons.has("camera") and not pad.buttons.has("more"),"restore full controls")
	var copy=TouchLayout.new()
	copy.path=hud.layout.path
	copy.restore()
	check(not copy.simple and copy.saved==hud.layout.saved,"saved mode preserves offsets")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(copy.path))
	quit(errors)
