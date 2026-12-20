class_name TouchLayout
extends RefCounted

# Store anchor-relative changes in logical canvas units. Recheck the whole
# arrangement on rotation so a narrow display can't hide an essential button.
var path="user://controls.cfg"
var simple=true
var saved={}
var draft={}
var editing=false
var drag=""
var finger=-1
var grab=Vector2.ZERO
var warning=""
var defaults={}
var radii={}
var area=Rect2()
var positions={}

func _init():
	if "--test-profile" in OS.get_cmdline_user_args(): path="user://test-controls.cfg"

func restore():
	var config=ConfigFile.new()
	if config.load(path)!=OK: return
	simple=config.get_value("layout","simple",true)!=false
	if config.has_section("buttons"):
		for id in config.get_section_keys("buttons"):
			var delta=config.get_value("buttons",id)
			if delta is Vector2 and delta.is_finite(): saved[id]=delta

func begin():
	draft=saved.duplicate()
	editing=true
	drag=""
	warning=""

func store(offsets,compact):
	var config=ConfigFile.new()
	config.set_value("layout","simple",compact)
	for id in offsets: config.set_value("buttons",id,offsets[id])
	config.set_value("layout","version",1)
	return config.save(path)==OK

func toggle_mode():
	if not store(saved,not simple): return false
	simple=not simple
	return true

func commit():
	if not store(draft,simple):
		warning="Could not save layout"
		return false
	saved=draft.duplicate()
	editing=false
	return true

func arrange(size,inset):
	var w=size.x-inset.x
	var h=size.y-inset.y
	var left=inset.x
	var top=inset.y
	area=Rect2(inset,size-inset*2)
	# Stagger the rows to leave the central swipe lane open.
	defaults={
		"fire":Vector2(w-146,h-311),"aim":Vector2(w-309,h-311),
		"jump":Vector2(w-73,h-181),"dodge":Vector2(w-211,h-175),
		"crouch":Vector2(w-344,h-175),"reload":Vector2(w-74,h-447),
		"strike":Vector2(w-217,h-447),"heal":Vector2(left+205,top+area.size.y*.42),
		"pause":Vector2(w-132,top+146),"map":Vector2(w-263,top+146),
		"bag":Vector2(w-394,top+146),"shoulder":Vector2(left+74,top+area.size.y*.42),
		"grenade":Vector2(left+446,top+156),"trap":Vector2(left+336,top+area.size.y*.42),
		"gadget":Vector2(left+465,top+area.size.y*.42),"use":Vector2(w-354,h-440),
		"camera":Vector2(left+313,top+156),"stick":Vector2(left+205,h-250)}
	radii={"fire":86,"aim":70,"jump":64,"reload":61,"use":65,"stick":94}
	for id in defaults:
		if id not in radii: radii[id]=58
	# Compress the right-hand rows between the timer and ammo on notched screens.
	if area.size.y<704:
		var factor=(area.size.y-198)/506.0
		for id in defaults:
			if id in ["camera","stick","shoulder","heal","gadget","trap","grenade"]: continue
			var y=defaults[id].y-top
			if id not in ["bag","map","pause"]: y+=704-area.size.y
			defaults[id].y=top+88+(y-88)*factor
			radii[id]=floor(radii[id]*factor)
		for id in ["shoulder","heal","gadget","trap"]: defaults[id].y=top+284
		defaults.stick.y=top+448
	positions=defaults.duplicate()
	var offsets=draft if editing else saved
	for key in positions: positions[key]+=offsets.get(key,Vector2.ZERO)
	for key in offsets:
		if key in positions and not valid(key,positions[key]):
			positions=defaults.duplicate()
			if editing:
				draft.clear()
				warning="Layout reset to fit display"
			break

func valid(key,p):
	var r=radii.get(key,49)
	if not area.grow(-r).has_point(p): return false
	if p.distance_to(area.position+Vector2(120,118))<r+106: return false
	if key=="stick" and p.x>area.get_center().x*.68: return false
	if p.y-r<area.position.y+88 or p.y+r>area.end.y-110: return false
	if p.distance_to(area.get_center())<r+56: return false
	for other in positions:
		if other!=key and p.distance_to(positions[other])<r+radii.get(other,49)-2:
			return false
	return true

func handle(e):
	if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION: return ""
	var touch=e is InputEventScreenTouch or e is InputEventScreenDrag
	if not touch and not e is InputEventMouse: return ""
	var index=e.index if touch else -2
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		if not e.pressed:
			if index==finger: drag=""
			return ""
		if drag!="": return ""
		var local=e.position-Vector2(area.get_center().x,area.position.y)
		if local.y>=9 and local.y<78 and abs(local.x)<225:
			if local.x< -75: return "cancel"
			if local.x>75: return "save"
			draft.clear()
			warning=""
			return ""
		for key in positions:
			if e.position.distance_to(positions[key])<=radii.get(key,49):
				drag=key
				finger=index
				grab=e.position-positions[key]
				break
	elif drag!="" and index==finger:
		var p=e.position-grab
		if valid(drag,p):
			draft[drag]=p-defaults[drag]
			positions[drag]=p
			warning=""
		else: warning="Keep clear of other controls and the reticle"
	return ""
