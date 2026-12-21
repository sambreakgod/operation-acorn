extends Control

# A small inked radio portrait for each story beat.
const INK=Color("10253d")
const PAPER=Color("fff4cc")
const GOLD=Color("ffd248")
var chapter=0

func _init(i):
	chapter=i
	mouse_filter=MOUSE_FILTER_IGNORE

func disc(x,y,r,tint):
	draw_circle(Vector2(x,y),r+3,INK)
	draw_circle(Vector2(x,y),r,tint)

func _draw():
	var red=Color("c34235")
	var queen=chapter==5
	var general=chapter==0
	var fur=Color("944054") if queen else Color("b65a30") if general else Color("e88235")
	draw_rect(Rect2(Vector2.ZERO,size),INK)
	draw_rect(Rect2(5,5,size.x-10,size.y-10),Color("255e77") if queen else Color("258988"))
	for i in 18:
		for j in 12: draw_circle(Vector2(12+i*13,13+j*13),1.8,Color("10335460"))
	draw_circle(Vector2(122,85),72,GOLD)
	draw_colored_polygon(PackedVector2Array([Vector2(47,158),Vector2(94,110),Vector2(148,110),Vector2(196,158)]),INK)
	for sign_x in [-1,1]:
		var x=120+sign_x*40
		if queen:
			draw_line(Vector2(120,80),Vector2(x,22),INK,7)
			disc(x,22,6,red)
		else:
			disc(x,42,19,fur)
			disc(x,42,10,Color("fba673"))
	disc(120,86,55,fur)
	for sign_x in [-1,1]:
		disc(120+sign_x*23,81,15,PAPER)
		disc(125+sign_x*23,81,7,INK)
		draw_circle(Vector2(128+sign_x*23,78),3,PAPER)
		draw_circle(Vector2(120+sign_x*17,113),18,PAPER)
	disc(120,101,7,INK)
	draw_line(Vector2(111,119),Vector2(130,116),INK,3)
	if queen:
		draw_colored_polygon(PackedVector2Array([Vector2(92,51),Vector2(87,22),Vector2(107,34),Vector2(120,12),Vector2(133,34),Vector2(153,22),Vector2(148,51)]),GOLD)
		disc(120,37,5,red)
	elif general:
		draw_set_transform(Vector2(130,39),.12,Vector2(1,.34))
		disc(0,0,61,red)
		draw_set_transform(Vector2.ZERO)
		disc(105,38,8,GOLD)
	else:
		draw_arc(Vector2(120,87),60,PI,TAU,32,INK,8,true)
		disc(62,88,14,INK)
		disc(62,88,8,GOLD)
		draw_line(Vector2(62,88),Vector2(86,125),INK,6)
		disc(86,125,5,INK)
