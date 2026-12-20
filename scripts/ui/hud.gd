class_name Visor
extends Control

const INK=Color("101f1ded")
const CREAM=Color("fff5db")
const GOLD=Color("ffca61")
const MINT=Color("7ef3c2")
const RED=Color("ff795d")
const FONT_SIZE=16
var raid
var controls
var font
var mapping=false
var inset=Vector2.ZERO

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	font=ThemeDB.fallback_font

func text_at(pos,line,col=CREAM,px=FONT_SIZE,center=false):
	if center: pos.x-=font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	draw_string_outline(font,pos,line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color("06130fc4"))
	draw_string(font,pos,line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func plate(pos,dimensions,tint=INK):
	draw_rect(Rect2(pos,dimensions),tint)
	draw_rect(Rect2(pos,dimensions),Color("f8eab923"),false,1)

func bar(p,width,progress,color):
	draw_rect(Rect2(p,Vector2(width,7)),Color("46544b"))
	draw_rect(Rect2(p,Vector2(width*clampf(progress,0,1),7)),color)

func _draw():
	if not is_instance_valid(raid) or raid.outcome!="": return
	if mapping:
		draw_map()
		return
	var player=raid.player
	var clock=raid.clock
	var mid=size*.5
	var x=mid.x
	var left=inset.x+30
	var right=size.x-left
	var top=24+inset.y
	var base=size.y-top
	if player.pain>0 or "Venom" in player.effects:
		var a=player.pain*.38+.045
		draw_rect(Rect2(Vector2.ZERO,size),Color(.88,.13,.08,a))
		if player.pain>0:
			draw_arc(mid,112,player.direction-1.38,player.direction-1.79,14,RED,7)
	plate(Vector2(left,top),Vector2(230,67))
	draw_rect(Rect2(left,top,4,67),GOLD)
	text_at(Vector2(left+18,top+25),raid.location.to_upper(),GOLD,16)
	text_at(Vector2(left+18,top+51),"OAKWOOD   /   SECTOR  01",CREAM,13)
	plate(Vector2(right-193,top),Vector2(193,51))
	text_at(Vector2(right-178,top+32),clock.phase(),GOLD,14)
	text_at(Vector2(right-90,top+34),RaidClock.stamp(ceil(1800-clock.elapsed)),CREAM,25)
	var heading=fposmod(-rad_to_deg(player.yaw),360)
	for i in range(-8,9):
		var deg=round(heading/15)*15+i*15
		var px=x+(deg-heading)*2.12
		draw_line(Vector2(px,top),Vector2(px,top+6),CREAM)
		if int(deg)%45==0:
			text_at(Vector2(px,top+26),["N","NE","E","SE","S","SW","W","NW"][posmod(int(deg/45),8)],CREAM,15,true)
	draw_line(Vector2(x,top-7),Vector2(x,top+7),GOLD,3)
	var nearest=INF
	var index=0
	for i in raid.forest.beacons.size():
		var delta=raid.forest.beacons[i].position-player.position
		if delta.length()<nearest:
			nearest=delta.length()
			index=i
	if clock.beacon!=-1: index=clock.beacon
	var offset=raid.forest.beacons[index].position-player.position
	var bearing=wrapf(atan2(offset.x,-offset.z)+player.yaw,-PI,PI)
	var px=x+clamp(rad_to_deg(bearing)*2.12,-286,286)
	text_at(Vector2(px,top+49),"◆ "+Oakwood.CALLSIGNS[index]+"  %dm"%offset.length(),MINT,16,true)
	if clock.beacon!=-1:
		var secs=clock.arrival-clock.elapsed
		var bx=left+184
		plate(Vector2(left,top+77),Vector2(368,49))
		text_at(Vector2(bx,top+103),("Hold the ring" if offset.length()<=4 else "Return to the ring")+"    /    %02d s"%ceil(secs),MINT,19,true)
		bar(Vector2(bx-174,top+113),348,1-secs/30,MINT)
	if is_instance_valid(raid.queen) and not raid.queen.dead:
		text_at(Vector2(x,top+142),"THE ANT QUEEN",RED,18,true)
		bar(Vector2(x-160,top+151),320,raid.queen.hp/raid.queen.cfg[0],RED)
	if raid.toast_time>0:
		text_at(Vector2(x,base-114),raid.toast,GOLD,17,true)
	if raid.prompt!="":
		plate(Vector2(x-162,mid.y+86),Vector2(324,44))
		text_at(Vector2(x,mid.y+114),("USE" if controls.mobile else "[ E ]")+"   "+raid.prompt,GOLD,17,true)
	for i in 4:
		var v=Vector2.RIGHT.rotated(i*PI/2+(PI/4 if player.hit>0 else 0.0))
		var radius=5+(1-player.zoom)*5
		draw_line(mid+v*radius,mid+v*(radius+7),Color("452f20"),4)
		draw_line(mid+v*radius,mid+v*(radius+7),RED if player.hit>0 else CREAM,2)
	draw_circle(mid,1.85,GOLD)
	if player.busy>0: text_at(mid+Vector2(0,44),player.activity.to_upper()+"   %.1f"%player.busy,GOLD,16,true)
	plate(Vector2(left,base-89),Vector2(288,89))
	text_at(Vector2(left+15,base-59),"+  %d"%ceil(player.hp),CREAM,22)
	text_at(Vector2(left+101,base-60),"ARM   %d"%player.armor,Color("9acbdf"),14)
	text_at(Vector2(left+198,base-60),"STA   %d"%player.stamina,GOLD,14)
	bar(Vector2(left+15,base-43),258,player.hp/player.traits[4],MINT if player.hp>32 else RED)
	bar(Vector2(left+15,base-24),258,player.stamina/player.traits[3],GOLD)
	var status=player.effects.keys()
	if player.tired: status.append("Exhausted")
	if player.climbing: status.append("Climbing")
	text_at(Vector2(left,base-103),"   /   ".join(status).to_upper(),RED,17)
	plate(Vector2(right-284,base-89),Vector2(284,89))
	var w=Catalog.GUNS[player.weapon]
	text_at(Vector2(right-265,base-60),w.name.to_upper(),Catalog.color(player.weapon),13 if w.name.length()>22 else 17)
	text_at(Vector2(right-265,base-21),"%02d"%min(player.loaded[player.weapon],player.rounds(player.weapon)),CREAM,31)
	text_at(Vector2(right-208,base-22),"/  %d   %s"%[max(0,player.rounds(player.weapon)-player.loaded[player.weapon]),w.ammo],CREAM,16)
	text_at(Vector2(right-68,base-22),"%d%%"%player.wear[player.weapon],GOLD,14)
	if controls.mobile: touch_layout()
	else:
		var meds=0
		for item in Catalog.MEDS: meds+=raid.profile.bag.get(item,0)
		plate(Vector2(x-190,base-48),Vector2(380,45))
		text_at(Vector2(x,base-20),"H   Meds ×%d       TAB   Pack       M   Map"%meds,CREAM,15,true)

func touch_layout():
	var w=size.x-inset.x
	var h=size.y-inset.y
	controls.buttons={
		"fire":Vector2(w-115,h-223),"aim":Vector2(w-215,h-180),"jump":Vector2(w-58,h-145),
		"reload":Vector2(w-320,h-173),"crouch":Vector2(w-310,h-263),"cycle":Vector2(w-205,h-274),
		"bag":Vector2(w-64,142+inset.y),"map":Vector2(w-158,142+inset.y),"pause":Vector2(w-252,142+inset.y),
		"heal":Vector2(w-410,h-163),"strike":Vector2(w-67,h-320),"gadget":Vector2(w-159,h-361)}
	if raid.prompt!="": controls.buttons.use=Vector2(w-408,h-268)
	for key in controls.buttons:
		var pos=controls.buttons[key]
		draw_circle(pos,38,Color("172825c0"))
		draw_arc(pos,38,0,TAU,36,GOLD if key in ["fire","use"] else CREAM,2)
		text_at(pos+Vector2(0,5),key.to_upper(),CREAM,14,true)
	var p=controls.origin if controls.fingers.values().has("move") else Vector2(inset.x+166,h-226)
	draw_circle(p,74,Color("16232282"))
	draw_circle(p+controls.stick*52,28,Color("fff5db9d"))

func draw_map():
	draw_rect(Rect2(Vector2.ZERO,size),Color("0b1e1bef"))
	var center=size*.5
	var scale_map=(size.y-116)/160
	for i in range(-4,5):
		var a=i*20*scale_map
		var b=80*scale_map
		draw_line(center+Vector2(a,-b),center+Vector2(a,b),Color("c5d38a2b"))
		draw_line(center+Vector2(-b,a),center+Vector2(b,a),Color("c5d38a2b"))
	for entry in raid.forest.trees:
		draw_circle(center+entry[0]*scale_map,entry[1]*scale_map,Color("b9bb6542"))
	for name_ in Oakwood.PLACES:
		var p=center+Oakwood.PLACES[name_]*scale_map
		draw_circle(p,8,GOLD)
		text_at(p+Vector2(0,-15),name_,CREAM,17,true)
	for i in Oakwood.EXITS.size():
		text_at(center+Oakwood.EXITS[i]*scale_map,"◆ "+Oakwood.CALLSIGNS[i],MINT,18,true)
	var point=center+Oakwood.flat(raid.player.position)*scale_map
	draw_circle(point,7,CREAM)
	draw_line(point,point+Vector2.UP.rotated(-raid.player.yaw)*24,CREAM,4)
	text_at(Vector2(59,85),"OAKWOOD",GOLD,31)
	text_at(Vector2(59,123),"◆  Extraction",MINT)
	text_at(Vector2(59,155),"●  Your position",CREAM)
	text_at(Vector2(59,187),"●  Landmark",GOLD)
	text_at(Vector2(59,238),"Tap or press M to close",CREAM,15)
