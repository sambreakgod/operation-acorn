extends SceneTree

const SIZE=Vector2(1280,720)
var errors=0

func check(ok,label):
	if ok: print("PASS ",label)
	else:
		printerr("FAIL ",label)
		errors+=1

func send(pad,action,index,point,time=null):
	var pos=point/SIZE
	pad.handle(pad.web_event([action,index,pos.x,pos.y,time],SIZE),SIZE.x)

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	var pad=Controls.new()
	pad.mobile=true
	var fine=Vector2(3,-2)
	var fast=Vector2(32,-5)
	var normal_fine=pad.swipe_turn(fine,.016)
	var normal_fast=pad.swipe_turn(fast,.016)
	pad.steer(Vector2(0,-11))
	check(pad.stick.y<0 and not pad.sample(.016).relaxed_touch,"standard response by default")
	pad.relaxed=true
	pad.steer(Vector2(0,-11))
	check(pad.stick==Vector2.ZERO,"thumb jitter stays at rest")
	pad.steer(Vector2(5,-45))
	check(absf(pad.stick.x)<.02 and pad.stick.length()>.25 and pad.stick.length()<.55,"slight drift damped at walking pace")
	pad.steer(Vector2(61,-61))
	check(pad.stick.is_equal_approx(Vector2(1,-1).normalized()) and not pad.sprinting,"full diagonal run before sprint")
	pad.steer(Vector2(0,-96))
	check(pad.sprinting,"deliberate sprint")
	pad.reset()
	var start=Vector2(200,520)
	var view=Vector2(970,350)
	send(pad,"down",1,start,0)
	send(pad,"move",1,start+Vector2(2,-88),16)
	send(pad,"down",2,view,0)
	send(pad,"move",2,view+fine,16)
	var cmd=pad.sample(.033)
	check(cmd.relaxed_touch and cmd.move==Vector2.UP and cmd.look.is_equal_approx(normal_fine*.70),"precise browser swipe while running")
	send(pad,"move",2,view+fine+fast,32)
	check(pad.sample(.016).look.is_equal_approx(normal_fast),"quick turn speed preserved")
	send(pad,"up",2,view+fine+fast,33)
	cmd=pad.sample(.016)
	check(cmd.move==Vector2.UP and cmd.look==Vector2.ZERO,"no camera coast on thumb release")
	send(pad,"down",3,view)
	send(pad,"move",3,view+fine)
	send(pad,"up",1,start)
	cmd=pad.sample(.016)
	check(cmd.move==Vector2.ZERO and cmd.move_id==-1 and cmd.look.is_equal_approx(normal_fine*.70),"native swipe continues on stick release")
	pad.reset()
	pad.mobile=false
	check(not pad.sample(.016).relaxed_touch and pad.swipe_turn(fine,.016)==normal_fine,"desktop unaffected")
	quit(errors)
