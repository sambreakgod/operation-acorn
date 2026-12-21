extends Control
# A cut-paper forest on the environment's background canvas. The live operator
# and plinth render in front, with menu controls in the foreground canvas.
func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func blob(p,r,c):
	draw_circle(p,r,Color(c),true,-1,false)

func crown(p,r,c):
	for i in 7:
		blob(p+Vector2(cos(i*.9),sin(i*.9)*.73)*r*.65,r*(.45+.08*sin(i*4)),c)
	blob(p,r*.65,c)

func _draw():
	var w=size.x
	var h=size.y
	var sun=Vector2(w*.72,h*.4)
	# Painted bands, distant alpine peaks and backlit evergreens.
	for i in 80:
		var t=i/79.
		var tone=Color("2185c5").lerp(Color("75dfea"),smoothstep(0,.45,t))
		tone=tone.lerp(Color("ffe6aa"),smoothstep(.3,.66,t))
		draw_rect(Rect2(0,h*i/80.,w,h/80.+1),tone)
	blob(sun,h*.18,"fff5ba")
	for i in 18:
		var d=Vector2.RIGHT.rotated(i*TAU/18)
		draw_colored_polygon([sun,sun+d*w*2,sun+d.rotated(.16)*w*2],Color("fffdd82a"))
	for i in range(7,0,-1): blob(sun,80+i*44,"ffffce1b")
	for i in 7:
		var p=Vector2((i-.18)*w/6,h*(.18+.12*sin(i*5.2)))
		for j in 5:
			blob(p+Vector2(29*j,-8-16*sin(j*.8)),22+11*sin(j*.8),"fffde5")
		draw_line(p+Vector2(-7,11),p+Vector2(126,11),Color("fffde5"),8)
	for i in 11:
		var peak=Vector2(w*i/10,h*(.39+.087*sin(i*7.62)))
		var left=peak+Vector2(-w*.2,h*.36)
		var right=peak+Vector2(w*.21,h*.36)
		var spur=peak+Vector2(w*.06,h*.36)
		draw_colored_polygon([left,peak,spur],Color("508ca7"))
		draw_colored_polygon([spur,peak,right],Color("88bcc6"))
		draw_colored_polygon([peak.lerp(left,.25),peak,peak.lerp(right,.21),peak.lerp(spur,.16),peak.lerp(left.lerp(spur,.62),.29)],Color("fdf7d8"))
	for i in 68:
		var base=Vector2(w*i/67,h*.68)
		var tall=h*(.12+.09*cos(i*1.86))
		for j in 3:
			var p=base-Vector2.DOWN*tall*j*.26
			var side=Vector2.RIGHT*tall*(.32-.06*j)
			draw_colored_polygon([p-side,p+side,p-Vector2.DOWN*tall*.64],Color("287e85"))
	# Distant treetops and the crooked branches of the foreground oaks.
	for layer in 3:
		var c=["4fa9a0","268f89","156376"][layer]
		var y=h*(.69+.09*layer)
		draw_rect(Rect2(0,y,w,h-y),Color(c))
		for i in range(-1,int(w/95)+3):
			crown(Vector2(95*i,y+32*sin(i*8.2+layer)),82,c)
	for side in [-1,1]:
		var x=0 if side==-1 else w
		var p=Vector2(x-side*26,h*.68)
		var elbow=p+Vector2(side*27,-h*.41)
		for offset in [0,1]:
			var col=Color("28506b" if offset==0 else "935043")
			var fat=138 if offset==0 else 111
			draw_line(p+Vector2.DOWN*h*.35,elbow,col,fat)
			draw_line(elbow,elbow+Vector2(-side*126,-h*.33),col,fat*.57)
			draw_polyline([p,elbow+Vector2(-side*124,h*.12),elbow+Vector2(-side*176,-35)],col,fat*.31)
		for i in 5:
			var b=Vector2(x-side*i*61,24+cos(i*1.4)*58-i*21)
			crown(b,104,"ef5d33")
			crown(b-Vector2(0,33),99,"ff9c19")
			crown(b-Vector2(0,79),87,"ffdb31")
		crown(Vector2(x-side*164,h*.23),65,"f87821")
		crown(Vector2(x-side*163,h*.23-30),57,"ffb41d")
		crown(Vector2(x-side*52,h*.4),80,"f57a25")
		crown(Vector2(x-side*52,h*.4-31),76,"ffc526")
	for layer in 3:
		for i in range(-1,int(w/97)+3):
			var p=Vector2(i*97,h*(.85+layer*.12)+37*cos(i*1.1+layer))
			crown(p,109,["abdf37","43bc58","077c68"][layer])
			for j in 3:
				var d=Vector2.RIGHT.rotated(i+j*2)
				blob(p+d*53,5+j,"fff7ac" if layer!=2 else "65cc5a")
	for i in 8:
		var pos=Vector2(w*(.46+.027*i),h*(.15+.021*abs(4-i)+.027*sin(i*2)))
		var span=6+i%3*2
		draw_polyline([pos+Vector2(-span,-4),pos,pos+Vector2(span,-5)],Color("245173"),2.4,true)
	for i in 24:
		var p=Vector2(fposmod(i*379,w),fposmod(i*121,h))
		var d=Vector2.RIGHT.rotated(i*7.45)
		var a=d.orthogonal()
		draw_colored_polygon([p-d*15,p+a*6,p+d*15,p-a*6],Color("ff9834" if i%2 else "fff499"))

static func podium(parent):
	var m=Carve.new()
	var root=Vector3(1.43,-.025,1)
	m.beam(root-Vector3.UP,root,1.48,1.26,"814237",28,.32)
	for i in 28:
		var d=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/28)
		m.beam(root+d*1.37-Vector3.UP*.92,root+d*1.2,.142,.107,"b9572d" if i%3 else "673034",6)
	for i in 7:
		var a=root+Vector3.UP*i*.003
		m.beam(a,a+Vector3.UP*.003,1.24-i*.147,1.24-i*.147,"ffc66a" if i%2==0 else "ea9243",32)
	m.oval(root+Vector3.UP*.021,Vector3(.71,.013,.5),"a45132")
	for i in 11:
		var p=root+Vector3.RIGHT.rotated(Vector3.UP,i*.42-.67)*1.17
		for j in 3:
			m.oval(p+Vector3.RIGHT*(j-1)*.106,Vector3(.16,.16+.07*sin(i+j),.18),["85c41e","c0df28","54ac41"][j],7,4)
	for i in 3:
		var p=root+Vector3(.79+i*.16,0,.53-i*.33)
		var tip=p+Vector3.UP*(.23+.19*sin(i*1.9))
		m.beam(p,tip,.063,.046,"fff2bd")
		m.oval(tip,Vector3(.18,.125,.18),"ff3827")
		for j in 5:
			m.oval(tip+Vector3(.11,.09,0).rotated(Vector3.UP,j*1.257),Vector3.ONE*.03,"fff6de",6,3)
	return m.attach(parent)
