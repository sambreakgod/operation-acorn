class_name Controls
extends RefCounted

const KEYS={
	"forward":KEY_W,"back":KEY_S,"left":KEY_A,"right":KEY_D,"jump":KEY_SPACE,"sprint":KEY_SHIFT,
	"crouch":KEY_CTRL,"reload":KEY_R,"use":KEY_E,"strike":KEY_F,"bag":KEY_TAB,
	"slot1":KEY_1,"slot2":KEY_2,"slot3":KEY_3,"shoulder":KEY_Q,"gadget":KEY_G,
	"grenade":KEY_B,"trap":KEY_T,"camera":KEY_C,"map":KEY_M,"pause":KEY_ESCAPE,"dodge":KEY_ALT,"heal":KEY_H,"cycle":KEY_V
}
const PAD={"jump":JOY_BUTTON_A,"dodge":JOY_BUTTON_B,"use":JOY_BUTTON_X,"reload":JOY_BUTTON_Y,
	"sprint":JOY_BUTTON_LEFT_STICK,"crouch":JOY_BUTTON_RIGHT_STICK,"cycle":JOY_BUTTON_RIGHT_SHOULDER,
	"strike":JOY_BUTTON_LEFT_SHOULDER,"heal":JOY_BUTTON_DPAD_UP,"gadget":JOY_BUTTON_DPAD_DOWN,
	"grenade":JOY_BUTTON_PADDLE1,"trap":JOY_BUTTON_PADDLE2,"camera":JOY_BUTTON_MISC1,"map":JOY_BUTTON_DPAD_LEFT,"shoulder":JOY_BUTTON_DPAD_RIGHT,"pause":JOY_BUTTON_START,"bag":JOY_BUTTON_BACK}
var mobile=OS.has_feature("mobile") or (OS.has_feature("web") and DisplayServer.is_touchscreen_available()) or "--touch" in OS.get_cmdline_user_args()
var fingers={}
var last_point={}
var web_input=null
var origin=Vector2.ZERO
var stick=Vector2.ZERO
var look=Vector2.ZERO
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
	# Follow long swipes so a reversal doesn't require crossing the full screen.
	if distance>STICK_RADIUS*1.35:
		origin=point-delta.normalized()*STICK_RADIUS*1.35
	var strength=clampf((distance-11)/(STICK_RADIUS-11),0,1)
	stick=delta.normalized()*strength
	sprinting=stick.y<-.55 and distance>STICK_RADIUS*(.88 if sprinting else 1.08)

func release(index,canceled):
	var action=fingers.get(index)
	if action=="move":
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
	return event

func handle(e,width):
	if mobile and (e is InputEventMouseMotion or e is InputEventMouseButton) and e.device==InputEvent.DEVICE_ID_EMULATION:
		return
	if e is InputEventMouseMotion: look+=e.relative
	if e is InputEventScreenTouch:
		mobile=true
		if not e.pressed or e.canceled:
			release(e.index,e.canceled)
			return
		last_point[e.index]=e.position
		var action=""
		if weapon_panel.has_point(e.position): action="cycle"
		if use_panel.has_point(e.position): action="use"
		for key in buttons:
			if e.position.distance_to(buttons[key])<=radii.get(key,44):
				action=key
				break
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
		else: fingers[e.index]="look"
	elif e is InputEventScreenDrag:
		if not last_point.has(e.index): return
		var delta=e.position-last_point[e.index]
		last_point[e.index]=e.position
		match fingers.get(e.index):
			"move": steer(e.position)
			"look","fire","aim","jump","dodge","crouch","strike","reload","use":
				if fingers[e.index]=="aim" and delta.length()>4: aim_dragged=true
				# Roughly a quarter turn per 360 canvas units at default sensitivity.
				look+=delta*Vector2(1.78,1.25)
	elif e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton:
		for key in KEYS:
			if e.is_action_pressed(key): taps[key]=true
		if not mobile and e.is_action_pressed("fire"): taps.fire=true

func reset():
	expanded=false
	fingers.clear()
	last_point.clear()
	stick=Vector2.ZERO
	taps.clear()
	look=Vector2.ZERO
	aiming=false
	crouching=false
	sprinting=false
	fire_buffer=0

func sample(dt):
	var pad=Vector2(Input.get_joy_axis(0,JOY_AXIS_RIGHT_X),Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y))
	if pad.length()>.17: look+=pad*dt*880
	var movement=Input.get_vector("left","right","forward","back",.18)
	if stick.length()>movement.length(): movement=stick
	var cmd=taps.duplicate()
	cmd.move=movement
	cmd.looking="look" in fingers.values()
	cmd.move_id=move_id if stick.length()>.01 else -1
	cmd.look=look
	cmd.assist=mobile or not Input.get_connected_joypads().is_empty()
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
