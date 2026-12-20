extends SceneTree
const Layout=preload("res://scripts/ui/touch_layout.gd")
var errors=0

func verify(condition,label):
	if not condition:
		printerr("FAIL ",label)
		errors+=1
	else: print("PASS ",label)

func _initialize():
	var l=Layout.new()
	l.path="user://layout-regression.cfg"
	var size=Vector2(1280,720)
	var inset=Vector2(32,8)
	for dimensions in [size,Vector2(1600,720),Vector2(1280,960),Vector2(1280,1280)]:
		l.arrange(dimensions,inset)
		for id in l.positions: verify(l.valid(id,l.positions[id]),"clear button "+id)
	l.arrange(size,Vector2(60,32))
	for id in l.positions: verify(l.valid(id,l.positions[id]),"notched screen "+id)
	l.begin()
	l.arrange(size,inset)
	var press=InputEventScreenTouch.new()
	press.index=3
	press.position=l.positions.fire
	press.pressed=true
	l.handle(press)
	var drag=InputEventScreenDrag.new()
	drag.index=2
	drag.position=Vector2(685,205)
	l.handle(drag)
	verify(l.positions.fire==press.position,"second touch ignored")
	drag.index=3
	drag.position=l.positions.aim
	l.handle(drag)
	verify(l.positions.fire==press.position,"overlap prevented")
	drag.position=Vector2(685,205)
	l.handle(drag)
	verify(l.positions.fire==drag.position,"drag")
	press.pressed=false
	l.handle(press)
	verify(l.commit(),"save")
	var fresh=Layout.new()
	fresh.path=l.path
	fresh.restore()
	fresh.arrange(size,inset)
	verify(fresh.positions.fire==drag.position,"reload")
	fresh.arrange(size+Vector2(320,0),inset)
	verify(fresh.positions.fire==drag.position+Vector2(320,0),"right anchor")
	fresh.begin()
	press.pressed=true
	press.position=Vector2(800,48)
	fresh.handle(press)
	fresh.arrange(size,inset)
	verify(fresh.positions.fire==l.defaults.fire and fresh.saved.has("fire"),"reset leaves saved layout until commit")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(l.path))
	quit(errors)
