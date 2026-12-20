class_name ItemButton
extends Button

var item
var origin
var transfer:Callable

func _get_drag_data(_at):
	var preview=Label.new()
	preview.text=Catalog.title(item)
	preview.modulate=Catalog.color(item)
	set_drag_preview(preview)
	return {"id":item,"from":origin,"action":transfer}

func _can_drop_data(_at,data):
	return data is Dictionary and data.has("from") and not is_same(origin,data.from)

func _drop_data(_at,data):
	data.action.call()

func _draw():
	if item==null: return
	var p=Vector2(22,size.y*.5)
	var tint=Catalog.color(item)
	draw_rect(Rect2(0,2,3,size.y-4),tint)
	if item in Catalog.MEDS:
		for d in [Vector2(18,6),Vector2(6,18)]: draw_rect(Rect2(p-d*.5,d),tint)
	elif item in Catalog.PLANS:
		draw_rect(Rect2(p-Vector2(8,10),Vector2(16,20)),tint,false,2)
		for y in [-5,0,5]: draw_line(p+Vector2(-4,y),p+Vector2(4,y),tint,2)
	elif item in Catalog.GUNS:
		draw_line(p+Vector2(-10,1),p+Vector2(10,-6),tint,5)
		draw_line(p+Vector2(-6,2),p+Vector2(-3,10),tint,5)
	elif item in ["Pebbles","Seeds","Cones"]:
		for i in range(-1,2): draw_line(p+Vector2(i*6,6),p+Vector2(i*6,-6),tint,4)
	else:
		for i in 4: draw_line(p+Vector2.UP.rotated(i*PI/2)*10,p+Vector2.UP.rotated((i+1)*PI/2)*10,tint,3)
