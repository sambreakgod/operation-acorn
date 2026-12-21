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
		printerr("FAIL ",line)
		failed+=1

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.profile=Profile.new()
	g.profile.path="user://timing-test.json"
	g.menus.profile=g.profile
	g.menus.change("Combat tips")
	g.back()
	check(g.menus.state=="How to play","guide navigation")
	g.deploy()
	g.set_physics_process(false)
	var r=g.raid
	var p=r.player
	var t=p.timing
	var base=Vector3(0,85,65)
	r.forest.solid(base-Vector3.UP*.1,Vector3(32,.2,32))
	p.position=base
	var u=r.spawn("Stag",base+Vector3.FORWARD*5)
	u.target=p
	u.windup=.19
	u.heading=Vector3.BACK
	await physics_frame
	t.warn(r)
	check(t.threat==u,"incoming warning")
	var cover=r.forest.solid(base+Vector3(0,1,-3),Vector3(3,3,.5))
	await physics_frame
	t.warn(r)
	check(t.threat==null,"no warning behind wall")
	cover.queue_free()
	await physics_frame
	p.dodge=.42
	p.dash=Vector3.RIGHT
	t.dive_started(p)
	check(t.counter==2.5,"reward on lateral dive")
	u.position=base+Vector3.FORWARD*1.15
	var before=p.hp
	u.bite()
	check(p.hp==before and u.cooldown>0 and p.effects.is_empty(),"dodge bite and bleed")
	p.dodge=.1
	check(not t.evade(p),"no immunity at end of dive")
	p.dodge=0
	p.shoot(false)
	check(is_equal_approx(r.bullets.back().power,34.*1.35) and t.counter==0,"one enhanced shot")
	p.shoot(false)
	check(r.bullets.back().power==34 and Catalog.GUNS.Sling.damage==34,"next shot normal")
	u.windup=.51
	r.damage(u,10,p.position,true)
	check(u.windup>0,"ordinary hit")
	r.damage(u,10,p.position,true,true)
	check(u.windup==0 and u.stagger>=.4,"interrupt")
	u.boss=true
	u.windup=.5
	t.interrupt(p,u,true)
	check(u.windup==.5,"boss resistance")
	u.boss=false
	u.windup=0.
	u.dart_warning=.34
	u.armour.fit(u,5)
	r.damage(u,15,p.position,true)
	check(u.dart_warning==0 and u.armour.hp<=0,"shell break cancels dart")
	t.counter=2.5
	t.tick(3,p)
	check(t.empower(p)==1.,"counter expires")
	var full=p.rounds("Sling")
	p.reload()
	p.busy=p.action_duration*.4
	g.controls.mobile=true
	g.controls.fire_buffer=.1
	var cmd=g.controls.sample(.016)
	t.fast_reload(p,cmd)
	check(not t.reload_attempted and p.busy>0,"held fire ignored")
	g.controls.taps.fire=true
	p.tick(.016,g.controls.sample(.016))
	check(p.busy==0 and p.loaded.Sling==5 and p.rounds("Sling")==full,"timed reload never adds reserve")
	p.loaded.Sling=1
	p.reload()
	t.fast_reload(p,{"reload":true})
	p.busy=p.action_duration*.4
	t.fast_reload(p,{"reload":true})
	check(p.busy>0 and p.loaded.Sling==1,"early tap locks out repeat attempts")
	p.select("Sling")
	check(p.busy==0 and p.loaded.Sling==1,"cancel unchanged")
	for dir in [Vector3.UP,Vector3.FORWARD]:
		for i in 8:
			var v=r.pellet_direction(dir,.12,i,8,.4)
			check(v.is_normalized() and (v==dir if i==0 else v.angle_to(dir)<.12),"pellet cone")
	print(checks," checks / ",failed," failed")
	g.queue_free()
	await process_frame
	quit(failed)
