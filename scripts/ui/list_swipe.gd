extends RefCounted

# Decide the gesture before Button or the engine's item drag can claim it.
# Each press owns its original column, even after the finger crosses the divider.
const SLOP=13.0
const FRICTION=8.5
const MOUSE=1000000
var finger=-1
var column
var button
var start=Vector2.ZERO
var last=Vector2.ZERO
var last_time=0
var offset=0.0
var speed=0.0
var mode=""
var preview

func clear():
	if is_instance_valid(preview): preview.queue_free()
	preview=null
	finger=-1
	button=null
	column=null
	mode=""
	speed=0.0

func list_at(ui,p):
	for sc in ui.scrolls.values():
		if sc.get_global_rect().has_point(p): return sc
	return null

func row_at(node,p):
	if node is Button: return node if not node.disabled else null
	for child in node.get_children():
		if child is Control and child.get_global_rect().has_point(p):
			return row_at(child,p)
	return null

func scroll(amount):
	var bar=column.get_v_scroll_bar()
	offset=clampf(offset+amount,0,maxf(0,bar.max_value-bar.page))
	column.scroll_vertical=roundi(offset)
	if offset<=0 or offset>=bar.max_value-bar.page: speed=0

func tick(dt):
	if finger!=-1 or not column: return
	if absf(speed)<22:
		clear()
		return
	var decay=exp(-FRICTION*dt)
	scroll(speed*(1.0-decay)/FRICTION)
	speed*=decay

func handle(ui,event):
	if ui.scrolls.is_empty(): return false
	if event is InputEventMouse:
		# Godot also sends a synthetic mouse press for the first finger.
		if event.device==InputEvent.DEVICE_ID_EMULATION:
			return finger!=-1 or list_at(ui,event.position)!=null
		if finger!=-1 and finger!=MOUSE: return false
		# Keep the real wheel, trackpad and scrollbar native. A left drag
		# over the rows follows the same directional lock as touch.
		var pointer
		if event is InputEventMouseButton:
			if event.button_index!=MOUSE_BUTTON_LEFT:
				if finger==-1: clear()
				return false
			if event.pressed:
				var sc=list_at(ui,event.position)
				if not sc: return false
				var bar=sc.get_v_scroll_bar()
				if bar.visible and bar.get_global_rect().has_point(event.position): return false
			elif finger!=MOUSE: return false
			pointer=InputEventScreenTouch.new()
			pointer.pressed=event.pressed
			pointer.canceled=event.canceled
		elif event is InputEventMouseMotion and finger==MOUSE:
			pointer=InputEventScreenDrag.new()
		else: return false
		pointer.index=MOUSE
		pointer.position=event.position
		event=pointer
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag): return false
	var p=event.position
	var now=Time.get_ticks_usec()
	if event is InputEventScreenTouch and event.pressed:
		if finger!=-1: return true
		var sc=list_at(ui,p)
		if not sc: return false
		var braking=column==sc and absf(speed)>50
		clear()
		column=sc
		finger=event.index
		button=row_at(sc.get_child(0),p)
		start=p
		last=p
		last_time=now
		offset=sc.scroll_vertical
		mode="stop" if braking else "tap"
		return true
	if finger==-1: return false
	if event.index!=finger: return true
	var shift=p-start
	if mode in ["stop","tap"] and shift.length()>SLOP:
		mode="scroll"
		if absf(shift.x)>absf(shift.y)*1.5 and button is ItemButton and ui.state in ["Pack","Storage"]:
			mode="move"
			preview=Label.new()
			preview.text=Catalog.title(button.item)
			preview.modulate=Catalog.color(button.item)
			preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
			ui.add_child(preview)
	if mode=="move": preview.position=p+Vector2(12,-40)
	if event is InputEventScreenDrag:
		if mode!="scroll": return true
		var delta=last.y-p.y
		var seconds=maxf(.008,(now-last_time)*.000001)
		var rate=clampf(delta/seconds,-1850,1850)
		speed=lerpf(speed,rate,.55) if signf(speed)==signf(rate) else rate
		scroll(delta)
		last=p
		last_time=now
		return true
	if event.canceled:
		clear()
		return true
	if mode=="scroll":
		scroll(last.y-p.y)
		finger=-1
		button=null
		if event.index==MOUSE or now-last_time>80000: speed=0
		return true
	var destination=list_at(ui,p)
	var tap=mode=="tap" and destination==column and button and button.get_global_rect().has_point(p)
	var transfer=mode=="move" and destination and destination!=column
	var selected=button
	clear()
	if tap or transfer: selected.pressed.emit()
	return true
