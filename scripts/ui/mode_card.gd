extends BaseButton

var battle=false
var headline
var caption
var heat=0.0

func setup(left,face,small):
	battle=left
	headline=face
	caption=small
	mouse_default_cursor_shape=CURSOR_POINTING_HAND
	focus_mode=FOCUS_ALL
	tooltip_text=""
	accessibility_name="Last Team Standing" if battle else "Extraction Shooter"

func _process(dt):
	var next=move_toward(heat,1.0 if is_hovered() or has_focus() else 0.0,dt*6)
	if heat!=next:
		heat=next
		queue_redraw()

func slab(rect,col,radius):
	var box=StyleBoxFlat.new()
	box.bg_color=col
	box.set_corner_radius_all(radius)
	box.corner_detail=14
	draw_style_box(box,rect)

func lettering(font,line,baseline,px,col,edge,weight):
	var p=Vector2((size.x-font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)*.5,baseline)
	draw_string_outline(font,p,line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,weight,edge)
	draw_string(font,p,line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func _draw():
	var ink=Color("24100b" if battle else "071e18")
	var rim=Color("ffac0a" if battle else "b2ef12")
	var lip=Color("af390a" if battle else "36851e")
	var top=Color("fff18a" if battle else "f1ff96")
	var line="LAST TEAM" if battle else "EXTRACTION"
	var second="STANDING" if battle else "SHOOTER"
	var y=size.y-220
	lettering(headline,line,y+6,46,lip,ink,15)
	lettering(headline,line,y,46,Color("fff9dc"),ink,8)
	lettering(headline,second,y+61,62,lip,ink,16)
	lettering(headline,second,y+54,62,rim,ink,8)
	lettering(caption,"Solo or duos   •   Outlast 12 rivals" if battle else "Loot   •   Fight   •   Extract",y+88,21,Color("fff6d6"),ink,6)
	var down=button_pressed
	var w=318+heat*20
	var rect=Rect2((size.x-w)*.5,y+106+(6 if down else 0),w,73)
	slab(rect.grow(5),ink,36)
	slab(rect,lip,31)
	rect.size.y-=7 if not down else 2
	slab(rect,top,31)
	slab(rect.grow(-3),rim.lightened(.18*heat),29)
	draw_arc(rect.position+Vector2(30,30),22,PI*1.08,PI*1.46,14,Color("fffedbbf"),4,true)
	draw_line(rect.position+Vector2(33,8),rect.position+Vector2(w-33,8),Color("fffedb87"),2,true)
	lettering(headline,"PLAY",rect.get_center().y+15,43,ink,top,2)
	if has_focus(): draw_arc(rect.get_center()+Vector2(w*.5+26,0),6,0,TAU,18,top,7,true)
