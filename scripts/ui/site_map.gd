extends RefCounted

# Amber Vault centreline, with a loop around each of the two egg chambers.
const LINES=[
	[Vector2(0,-56),Vector2(0,-37)],
	[Vector2(0,-1),Vector2(0,18)],
	[Vector2(-9,-37),Vector2(9,-37)],
	[Vector2(-9,-1),Vector2(9,-1)],
	[Vector2(-9,-37),Vector2(-9,-1)],
	[Vector2(9,-37),Vector2(9,-1)],
	[Vector2(-9,-19),Vector2(9,-19)]
]
const COPPER=Color("ffab56")
const CORAL=Color("ff685b")
const DARK=Color("142729")
const IVORY=Color("fff7d7")

static func tunnel_tint(edge):
	if edge[0].x==edge[1].x and edge[0].x!=0:
		return Color("74eed9") if edge[0].x<0 else COPPER
	return Color("efc477")

static func alarm_icon(hud,p,r,t):
	var tint=CORAL if t>0 else COPPER
	if t>0: hud.draw_arc(p,r+3+4*fposmod(-t,1),0,TAU,24,CORAL,2,true)
	hud.draw_circle(p,r+2,DARK,true,-1,true)
	hud.draw_circle(p,r,tint,true,-1,true)
	hud.draw_line(p-Vector2(0,r*.62),p+Vector2(0,r*.14),DARK,r*.33,true)
	hud.draw_circle(p+Vector2(0,r*.51),r*.18,DARK,true,-1,true)

static func atlas(hud,center,k):
	var sites=hud.raid.sites
	var chart=hud.chart
	if chart==2:
		for edge in LINES:
			hud.draw_line(center+edge[0]*k,center+edge[1]*k,tunnel_tint(edge),7,true)
		var at=center+sites.POINTS[3]*k
		hud.draw_line(at+Vector2(32,0),at+Vector2(46,0),COPPER,2)
		hud.text_at(at+Vector2(51,6),"Amber Vault",COPPER,17)
	if chart==0:
		for q in sites.SUPPLIES:
			var at=center+q*k
			hud.draw_rect(Rect2(at-Vector2.ONE*6,Vector2.ONE*12),DARK)
			hud.draw_rect(Rect2(at-Vector2.ONE*4,Vector2.ONE*8),hud.MINT)
		hud.text_at(Vector2(59,488),"■  Pantry",hud.MINT,17)
	for i in sites.POINTS.size():
		if sites.LAYERS[i]!=chart: continue
		var t=sites.status(hud.raid,i+1)
		if t==0: continue
		var p=center+sites.POINTS[i]*k
		# Separate the shop from the guardian star in the centre of the plaza.
		if chart==1: p+=Vector2(7,-4)
		alarm_icon(hud,p,9,t)
	var legend=Vector2(67,344 if chart else 628)
	alarm_icon(hud,legend,9,-1)
	hud.text_at(legend+Vector2(19,6),"Alarmed weapon",COPPER,17)
	hud.text_at(legend+Vector2(-8,32),"Opening marks the site for 12s",IVORY,15)
	if chart==1:
		hud.text_at(legend+Vector2(-8,69),"Crown Market  /  East shop",hud.GOLD,16)
	elif chart==2:
		hud.text_at(legend+Vector2(-8,69),"Follow either side of the nest",hud.GOLD,16)

static func radar(hud,center,projection,origin,level):
	var sites=hud.raid.sites
	for i in sites.POINTS.size():
		if sites.LAYERS[i]!=level: continue
		var delta=projection*(sites.POINTS[i]-origin)
		if delta.length_squared()>72*72: continue
		var t=sites.status(hud.raid,i+1)
		if t!=0: alarm_icon(hud,center+delta,6,t)
