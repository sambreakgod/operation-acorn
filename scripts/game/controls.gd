class_name Controls
extends RefCounted

const KEYS={
	"forward":KEY_W,"back":KEY_S,"left":KEY_A,"right":KEY_D,"jump":KEY_SPACE,"sprint":KEY_SHIFT,
	"crouch":KEY_CTRL,"reload":KEY_R,"use":KEY_E,"strike":KEY_F,"bag":KEY_TAB,
	"slot1":KEY_1,"slot2":KEY_2,"slot3":KEY_3,"shoulder":KEY_Q,"gadget":KEY_G,
	"map":KEY_M,"pause":KEY_ESCAPE,"dodge":KEY_ALT,"heal":KEY_H,"cycle":KEY_V
}
const PAD={"jump":JOY_BUTTON_A,"dodge":JOY_BUTTON_B,"use":JOY_BUTTON_X,"reload":JOY_BUTTON_Y,
	"sprint":JOY_BUTTON_LEFT_STICK,"crouch":JOY_BUTTON_RIGHT_STICK,"cycle":JOY_BUTTON_RIGHT_SHOULDER,
	"strike":JOY_BUTTON_LEFT_SHOULDER,"heal":JOY_BUTTON_DPAD_UP,"gadget":JOY_BUTTON_DPAD_DOWN,
	"map":JOY_BUTTON_DPAD_LEFT,"shoulder":JOY_BUTTON_DPAD_RIGHT,"pause":JOY_BUTTON_START,"bag":JOY_BUTTON_BACK}
var mobile=OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args()
var fingers={}
var origin=Vector2.ZERO
var stick=Vector2.ZERO
var look=Vector2.ZERO
var taps={}
var buttons={}
var assist=false

func _init():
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

func handle(e,width):
	if e is InputEventMouseMotion and not mobile: look+=e.relative
	if e is InputEventScreenTouch:
		if not e.pressed:
			if fingers.get(e.index)=="move": stick=Vector2.ZERO
			fingers.erase(e.index)
			return
		for key in buttons:
			if e.position.distance_to(buttons[key])<39:
				fingers[e.index]=key
				taps[key]=true
				return
		if e.position.x<width*.42 and not fingers.values().has("move"):
			fingers[e.index]="move"
			origin=e.position
		else: fingers[e.index]="look"
	elif e is InputEventScreenDrag:
		match fingers.get(e.index):
			"move": stick=((e.position-origin)/74.0).limit_length()
			"look","fire": look+=e.relative
	elif e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton:
		for key in KEYS:
			if e.is_action_pressed(key): taps[key]=true
		if e.is_action_pressed("fire"): taps.fire=true

func reset():
	fingers.clear()
	stick=Vector2.ZERO
	taps.clear()
	look=Vector2.ZERO

func sample(dt):
	var pad=Vector2(Input.get_joy_axis(0,JOY_AXIS_RIGHT_X),Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y))
	if pad.length()>.17: look+=pad*dt*880
	var movement=Input.get_vector("left","right","forward","back",.18)
	if stick.length()>movement.length(): movement=stick
	var cmd=taps.duplicate()
	cmd.move=movement
	cmd.look=look
	cmd.assist=mobile or not Input.get_connected_joypads().is_empty()
	for key in ["aim","fire","crouch","sprint","jump"]:
		cmd[key+"_held"]=fingers.values().has(key) or (Input.is_action_pressed(key) and not (mobile and key in ["fire","aim"]))
	if stick.length()>.95: cmd.sprint_held=true
	look=Vector2.ZERO
	taps.clear()
	return cmd
