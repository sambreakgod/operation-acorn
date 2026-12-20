class_name TouchLayout
extends RefCounted

# Store anchor-relative changes in logical canvas units. Recheck the whole
# arrangement on rotation so a narrow display can't hide an essential button.
var path="user://controls.cfg"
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
	if config.load(path)==OK and config.has_section("buttons"):
		for id in config.get_section_keys("buttons"):
			var delta=config.get_value("buttons",id)
			if delta is Vector2 and delta.is_finite(): saved[id]=delta

func begin():
	draft=saved.duplicate()
	editing=true
	drag=""
	warning=""

func commit():
	var config=ConfigFile.new()
	for id in draft: config.set_value("buttons",id,draft[id])
	config.set_value("layout","version",1)
	if config.save(path)!=OK:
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
	defaults={
		"fire":Vector2(w-178,h-292),"aim":Vector2(w-328,h-278),
		"jump":Vector2(w-76,h-174),"dodge":Vector2(w-186,h-167),
		"crouch":Vector2(w-298,h-165),"reload":Vector2(w-71,h-390),
		"strike":Vector2(w-212,h-433),"heal":Vector2(left+81,h-430),
		"pause":Vector2(w-68,top+141),"map":Vector2(w-174,top+141),
		"bag":Vector2(w-280,top+141),"shoulder":Vector2(left+80,top+146),
		"gadget":Vector2(left+203,h-430),"use":Vector2(w-355,h-415),
		"stick":Vector2(left+205,h-253)}
	radii={"fire":76,"aim":58,"jump":55,"reload":51,"use":56,"stick":94}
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
