class_name Controls
extends RefCounted

const KEYS={
	"forward":KEY_W,"back":KEY_S,"left":KEY_A,"right":KEY_D,"jump":KEY_SPACE,"sprint":KEY_SHIFT,
	"crouch":KEY_CTRL,"reload":KEY_R,"use":KEY_E,"strike":KEY_F,"bag":KEY_TAB,
	"slot1":KEY_1,"slot2":KEY_2,"slot3":KEY_3,"quick_item":KEY_4,"shoulder":KEY_Q,"gadget":KEY_G,
	"grenade":KEY_B,"trap":KEY_T,"camera":KEY_C,"map":KEY_M,"pause":KEY_ESCAPE,"dodge":KEY_ALT,"heal":KEY_H,"cycle":KEY_V,"swap":KEY_X,"plate":KEY_Z
}
const PAD={"jump":JOY_BUTTON_A,"dodge":JOY_BUTTON_B,"use":JOY_BUTTON_X,"reload":JOY_BUTTON_Y,
	"sprint":JOY_BUTTON_LEFT_STICK,"crouch":JOY_BUTTON_RIGHT_STICK,"cycle":JOY_BUTTON_RIGHT_SHOULDER,"swap":JOY_BUTTON_PADDLE3,"plate":JOY_BUTTON_PADDLE4,
	"strike":JOY_BUTTON_LEFT_SHOULDER,"heal":JOY_BUTTON_DPAD_UP,"gadget":JOY_BUTTON_DPAD_DOWN,
	"grenade":JOY_BUTTON_PADDLE1,"trap":JOY_BUTTON_PADDLE2,"camera":JOY_BUTTON_MISC1,"map":JOY_BUTTON_DPAD_LEFT,"shoulder":JOY_BUTTON_DPAD_RIGHT,"pause":JOY_BUTTON_START,"bag":JOY_BUTTON_BACK}
var mobile=OS.has_feature("mobile") or (OS.has_feature("web") and DisplayServer.is_touchscreen_available()) or "--touch" in OS.get_cmdline_user_args()
var relaxed=false
var fingers={}
var last_point={}
var sample_ms={}
var web_input=null
var origin=Vector2.ZERO
var stick=Vector2.ZERO
var look=Vector2.ZERO
var swipe=Vector2.ZERO
var swipe_elapsed=0.0
var tap_id=-1
var tap_start=Vector2.ZERO
var tap_age=0.0
var tap_window=0.0
var last_tap=Vector2.ZERO
var aim_origin=Vector2.ZERO
var taps={}
var buttons={}
const STICK_RADIUS=94.0
var rest=Vector2.ZERO
var radii={}
var expanded=false
var aiming=false
var crouching=false
var sprinting=false
var move_id=0
var weapon_panel=Rect2()
var swap_panel=Rect2()
var plate_panel=Rect2()
var use_panel=Rect2()
var aim_time=0.0
var aim_was_on=false
var aim_dragged=false
var fire_buffer=0.0

func _init():
	if OS.has_feature("web"):
		var bridge=JavaScriptBridge.get_interface("oakwoodTouches")
		if bridge and (mobile or bridge.touchscreen):
			mobile=true
			web_input=bridge
	for action in KEYS.keys()+["fire","aim"]:
		if InputMap.has_action(action): continue
		InputMap.add_action(action)
		if action in KEYS:
			var k=InputEventKey.new()
			k.physical_keycode=KEYS[action]
			InputMap.action_add_event(action,k)
		else:
			var m=InputEventMouseButton.new()
			m.button_index=MOUSE_BUTTON_LEFT if action=="fire" else MOUSE_BUTTON_RIGHT
			InputMap.action_add_event(action,m)
			var t=InputEventJoypadMotion.new()
			t.axis=JOY_AXIS_TRIGGER_RIGHT if action=="fire" else JOY_AXIS_TRIGGER_LEFT
			t.axis_value=1
			InputMap.action_add_event(action,t)
		if action in PAD:
			var b=InputEventJoypadButton.new()
			b.button_index=PAD[action]
			InputMap.action_add_event(action,b)
	for i in 4:
		var event=InputEventJoypadMotion.new()
		event.axis=JOY_AXIS_LEFT_X if i<2 else JOY_AXIS_LEFT_Y
		event.axis_value=-1 if i%2==0 else 1
		InputMap.action_add_event(["left","right","forward","back"][i],event)

func steer(point):
	var delta=point-origin
	var distance=delta.length()
	# Keep the floating origin one radius behind the thumb. Excess travel
	# shouldn't create a long dead journey when reversing direction.
	if distance>STICK_RADIUS*1.06:
		origin=point-delta.normalized()*STICK_RADIUS*1.06
	var gentle=relaxed and mobile
	var deadzone=12.0 if gentle else 9.0
	var run_radius=STICK_RADIUS*(.90 if gentle else 1.0)
	var strength=clampf((distance-deadzone)/(run_radius-deadzone),0,1)
	# Ease away from centre, then reach a full run before the sprint gate.
	strength=lerpf(strength,smoothstep(0,1,strength),.48)
	var direction=delta.normalized()
	if gentle:
		# Damp sideways wobble on straight runs and keep intentional diagonals.
		direction.x*=smoothstep(.035,.28,absf(direction.x))
		direction.y*=smoothstep(.035,.28,absf(direction.y))
		direction=direction.normalized()
	stick=direction*strength
	sprinting=stick.y<-.55 and distance>STICK_RADIUS*(.82 if sprinting else 1.0)

func release(index,canceled):
	var action=fingers.get(index)
	if index==tap_id:
		if canceled: tap_window=0
		if not canceled and tap_age<.19 and stick.length()>.35:
			if tap_window>0 and last_tap.distance_to(tap_start)<72:
				taps.dodge=true
				crouching=false
				tap_window=0
			else:
				last_tap=tap_start
				tap_window=.29
		tap_id=-1
	if action=="move":
		tap_window=0
		tap_id=-1
		stick=Vector2.ZERO
		sprinting=false
	if action=="aim":
		# A quick tap latches ADS. Holding or swiping gives temporary ADS.
		aiming=not aim_was_on if not canceled and aim_time<.29 and not aim_dragged else false
	if canceled and action:
		taps.erase(action)
		if action=="fire": fire_buffer=0
	fingers.erase(index)
	last_point.erase(index)
	sample_ms.erase(index)

func web_event(row, canvas_size):
	var event
	if row[0]=="move":
		event=InputEventScreenDrag.new()
	else:
		event=InputEventScreenTouch.new()
		event.pressed=row[0]=="down"
		event.canceled=row[0]=="cancel"
	event.index=int(row[1])
	event.position=Vector2(row[2],row[3])*canvas_size
	if row.size()>4 and row[4]!=null: event.set_meta("sample_ms",row[4])
	return event

func swipe_turn(distance,elapsed):
	var pace=distance.length()/maxf(elapsed,.001)
	var gain=.74+.26*smoothstep(60,440,pace)+.32*smoothstep(610,1700,pace)
	if relaxed and mobile:
		# Give fine corrections more travel without slowing quick turns.
		gain*=lerpf(.70,1.0,smoothstep(280,1250,pace))
	return distance*Vector2(1.78,1.25)*gain

func handle(e,width):
	if mobile and (e is InputEventMouseMotion or e is InputEventMouseButton) and e.device==InputEvent.DEVICE_ID_EMULATION:
		return
	if e is InputEventMouseMotion: look+=e.relative
	if e is InputEventScreenTouch:
		mobile=true
		if not e.pressed or e.canceled:
			if e.index==tap_id and tap_start.distance_to(e.position)>14:
				tap_id=-1
				tap_window=0
			release(e.index,e.canceled)
			return
		last_point[e.index]=e.position
		if e.has_meta("sample_ms"): sample_ms[e.index]=e.get_meta("sample_ms")
		var action=""
		if weapon_panel.has_point(e.position): action="cycle"
		if swap_panel.has_point(e.position): action="swap"
		if plate_panel.has_point(e.position): action="plate"
		if use_panel.has_point(e.position): action="use"
		for key in buttons:
			if e.position.distance_to(buttons[key])<=radii.get(key,44):
				action=key
				break
		if action!="":
			tap_window=0
			tap_id=-1
		if action=="more":
			expanded=not expanded
			fingers[e.index]="more"
			return
		if action!="":
			if action in fingers.values():
				fingers[e.index]="look"
				return
			fingers[e.index]=action
			taps[action]=true
			match action:
				"aim":
					aim_origin=e.position
					aim_time=0
					aim_dragged=false
					aim_was_on=aiming
					aiming=true
				"fire": fire_buffer=.13
				"crouch": crouching=not crouching
				"jump","dodge": crouching=false
			return
		if e.position.x<width*.42 and not fingers.values().has("move"):
			move_id+=1
			fingers[e.index]="move"
			origin=e.position
			if rest!=Vector2.ZERO and rest.distance_to(e.position)<STICK_RADIUS*1.2:
				origin=rest
			steer(e.position)
		else:
			fingers[e.index]="look"
			if e.position.x>width*.5 and stick.length()>.35 and not aiming and "fire" not in fingers.values():
				tap_id=e.index
				tap_start=e.position
				tap_age=0
	elif e is InputEventScreenDrag:
		if not last_point.has(e.index): return
		if e.index==tap_id and e.position.distance_to(tap_start)>14:
			tap_id=-1
			tap_window=0
		var delta=e.position-last_point[e.index]
		last_point[e.index]=e.position
		match fingers.get(e.index):
			"move": steer(e.position)
			"look","fire","aim","jump","dodge","crouch","strike","reload","use":
				if fingers[e.index]=="aim" and e.position.distance_to(aim_origin)>10: aim_dragged=true
				# Browser events may span several ticks or arrive together after a slow frame.
				# Measure speed per thumb and apply all displacement without trailing motion.
				var time=e.get_meta("sample_ms",-1.0)
				var elapsed=(time-sample_ms.get(e.index,time))*.001
				if time>=0: sample_ms[e.index]=time
				if elapsed>0 and delta!=Vector2.ZERO:
					var period=minf(.05,elapsed)
					look+=swipe_turn(delta,period)
					swipe_elapsed+=period
				else:
					swipe+=delta
	elif e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton:
		for key in KEYS:
			if e.is_action_pressed(key): taps[key]=true
		if not mobile and e.is_action_pressed("fire"): taps.fire=true

func reset():
	tap_id=-1
	tap_window=0
	swipe=Vector2.ZERO
	swipe_elapsed=0.0
	expanded=false
	fingers.clear()
	last_point.clear()
	sample_ms.clear()
	stick=Vector2.ZERO
	taps.clear()
	look=Vector2.ZERO
	aiming=false
	crouching=false
	sprinting=false
	fire_buffer=0

func sample(dt):
	tap_age+=dt
	tap_window=maxf(0,tap_window-dt)
	# Native drag events have no timestamps. Group them per simulation step.
	if swipe!=Vector2.ZERO: look+=swipe_turn(swipe,dt)
	swipe=Vector2.ZERO
	var pad=Vector2(Input.get_joy_axis(0,JOY_AXIS_RIGHT_X),Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y))
	if pad.length()>.17:
		var strength=clampf((pad.length()-.17)/.83,0,1)
		look+=pad.normalized()*pow(strength,1.5)*dt*1120
	var movement=Input.get_vector("left","right","forward","back",.18)
	if stick.length()>movement.length(): movement=stick
	var cmd=taps.duplicate()
	var has_pad=not Input.get_connected_joypads().is_empty()
	cmd.fresh_fire=taps.has("fire") or (has_pad and Input.is_action_just_pressed("fire"))
	cmd.move=movement
	cmd.relaxed_touch=relaxed and mobile
	cmd.looking="look" in fingers.values() and tap_id<0
	# A thumb can pass through neutral without leaving the stick. Preserve its
	# manual-look ownership until it is actually lifted.
	cmd.move_id=move_id if "move" in fingers.values() else -1
	cmd.look=look
	# ADS slowdown must use the same time base as the touch acceleration.
	if swipe_elapsed>0: cmd.look_speed=look.length()/swipe_elapsed
	swipe_elapsed=0.0
	cmd.assist=mobile or has_pad
	for key in ["aim","fire","crouch","sprint","jump"]:
		cmd[key+"_held"]=fingers.values().has(key) or (Input.is_action_pressed(key) and not (mobile and key in ["fire","aim"]))
	if mobile:
		aim_time+=dt
		cmd.aim_held=aiming or Input.get_joy_axis(0,JOY_AXIS_TRIGGER_LEFT)>.5
		cmd.crouch_held=cmd.crouch_held or crouching
		cmd.fire_held=cmd.fire_held or Input.get_joy_axis(0,JOY_AXIS_TRIGGER_RIGHT)>.5
		cmd.sprint_held=cmd.sprint_held or (sprinting and not cmd.fire_held)
		if fire_buffer>0: cmd.fire=true
		fire_buffer=maxf(0,fire_buffer-dt)
	look=Vector2.ZERO
	taps.clear()
	return cmd
