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
	if item=="Bark plate":
		for i in 3:
			draw_rect(Rect2(p+Vector2(-9,-9+6*i),Vector2(18,5)),Color("c77638"))
		for s in [-1,1]: draw_line(p+Vector2(5*s,-10),p+Vector2(5*s,9),tint,2)
	elif item=="Acorn grenade":
		draw_circle(p+Vector2(0,2),8,Color("ed8734"))
		draw_line(p+Vector2(-9,-4),p+Vector2(9,-4),Color("96522b"),6)
		draw_line(p+Vector2(0,-5),p+Vector2(5,-11),tint,3)
	elif item in Catalog.MEDS:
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
