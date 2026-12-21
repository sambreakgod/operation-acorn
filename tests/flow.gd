extends SceneTree
var errors=0
var passed=0

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	start.call_deferred()

func check(ok,line):
	if not ok:
		printerr("FAIL ",line)
		errors+=1
	else: passed+=1

func touch(pad,id,pos,pressed,cancel=false):
	var event=InputEventScreenTouch.new()
	event.index=id
	event.position=pos
	event.pressed=pressed
	event.canceled=cancel
	pad.handle(event,1280)

func drag(pad,id,pos):
	var event=InputEventScreenDrag.new()
	event.index=id
	event.position=pos
	pad.handle(event,1280)

func tap(pad,point):
	touch(pad,1,point,true)
	touch(pad,1,point,false)

func browser_turn(pad,hz,batch):
	pad.reset()
	var canvas=Vector2(1280,720)
	var turn=Vector2.ZERO
	var speed=0.0
	pad.handle(pad.web_event(["down",2,.6,.4,0],canvas),canvas.x)
	for i in range(1,hz+1):
		var t=float(i)/hz
		pad.handle(pad.web_event(["move",2,.6+.20*t,.4+.1*t,t*1000],canvas),canvas.x)
		if i%batch==0:
			var frame=pad.sample(1./60)
			turn+=frame.look
			speed+=frame.look_speed*batch/hz
	check(absf(speed-turn.length())<.01,"ADS uses actual swipe duration")
	pad.handle(pad.web_event(["up",2,.8,.5,1001],canvas),canvas.x)
	var released=pad.sample(1./60)
	check(released.look==Vector2.ZERO and not released.has("look_speed"),"released swipe stops immediately")
	return turn

func start():
	var pad=Controls.new()
	var left=Vector2(200,460)
	var right=Vector2(770,315)
	touch(pad,0,left,true)
	drag(pad,0,left-Vector2(0,106))
	tap(pad,right)
	var cmd=pad.sample(.08)
	check(cmd.sprint_held and not cmd.has("dodge"),"single tap keeps sprint")
	tap(pad,right+Vector2(12,0))
	cmd=pad.sample(.016)
	check(cmd.has("dodge") and cmd.move.y<-.9,"double tap during movement")
	check(not pad.sample(.016).has("dodge"),"only one dive")
	tap(pad,right)
	touch(pad,1,right,true)
	drag(pad,1,right+Vector2(50,0))
	touch(pad,1,right,false)
	check(not pad.sample(.016).has("dodge"),"swipe cancels double tap")
	tap(pad,right)
	pad.sample(.35)
	tap(pad,right)
	check(not pad.sample(.016).has("dodge"),"late tap ignored")
	touch(pad,1,right,true)
	touch(pad,1,right,false,true)
	tap(pad,right)
	check(not pad.sample(.016).has("dodge"),"cancelled touch clears gesture")
	pad.reset()
	touch(pad,1,right,true)
	drag(pad,1,right+Vector2(1,0))
	var slow=pad.sample(.016).look.x
	drag(pad,1,right+Vector2(31,0))
	var fast=pad.sample(.016).look.x
	check(slow>0 and slow<1.5 and fast/30>2,"precision and flick response")
	for i in 3: drag(pad,1,right+Vector2(41+10*i,0))
	check(is_equal_approx(pad.sample(.016).look.x,fast),"event batching")
	var reference=browser_turn(pad,60,1)
	check(reference.x>200 and reference.y>50,"browser swipe registers")
	check(reference.distance_to(browser_turn(pad,30,1))<.01,"30 Hz touch cadence")
	check(reference.distance_to(browser_turn(pad,120,4))<.01,"120 Hz touches batched over a slow frame")
	pad.reset()
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://flow-test.json"
	game.deploy()
	game.set_physics_process(false)
	var p=game.raid.player
	var base=Vector3(0,66,70)
	game.raid.forest.solid(base-Vector3.UP*.1,Vector3(32,.2,32))
	p.position=base
	await physics_frame
	var dt=1.0/60
	for i in 30: p.tick(dt,pad.sample(dt))
	touch(pad,0,left,true)
	drag(pad,0,left+Vector2(2,110))
	for i in 16: p.tick(dt,pad.sample(dt))
	check(abs(p.yaw)<.01 and p.velocity.z>4,"backpedal keeps camera")
	drag(pad,0,left-Vector2(0,114))
	for i in 30: p.tick(dt,pad.sample(dt))
	check(p.velocity.z< -8 and p.camera.fov>68,"reverse and sprint")
	p.profile.data.options.Shake=0
	p.tick(dt,pad.sample(dt))
	check(is_equal_approx(p.camera.fov,66),"motion effects off")
	touch(pad,0,left,false)
	for i in 7: p.tick(dt,pad.sample(dt))
	check(p.velocity.slide(Vector3.UP).length()<.1,"stop within seven ticks")
	touch(pad,0,left,true)
	drag(pad,0,left-Vector2(0,114))
	tap(pad,right)
	tap(pad,right)
	p.tick(dt,pad.sample(dt))
	check(p.dodge>0 and p.leaves.emitting and p.velocity.z< -9,"gesture starts dive with leaf burst")
	print(passed," passed / ",errors," failed")
	quit(errors)
