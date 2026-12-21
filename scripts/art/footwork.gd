extends RefCounted
# Two-segment hind legs. Each foot follows a planted arc in the scout's
# local frame. No physics bodies, raycasts or changes to the movement capsule.
const Hero=preload("res://scripts/art/hero.gd")
const LINK=.297
const ANKLE=.09
var thighs=[]
var shins=[]
var direction=Vector3.FORWARD
var weight=0.
var air=0.
var climb=0.
var crouch=0.
var fold=0.
var length=1.0
var stance=.5
var flight=0.
var previous=""

static func thigh(m,fur):
	m.oval(Vector3(0,-.106,.017),Vector3(.152,.212,.166),fur,11,6)
	m.oval(Vector3(0,-.234,0),Vector3(.124,.135,.123),fur,9,5)

static func shin(m,fur):
	m.beam(Vector3.ZERO,Vector3.DOWN*LINK,.111,.075,fur,9)
	m.oval(Vector3(0,-.023,0),Vector3(.11,.095,.115),fur,8,5)

static func foot(m,fur,s):
	m.oval(Vector3(0,0,-.058),Vector3(.121,.09,.197),fur)
	for j in [-1,0,1]:
		m.oval(Vector3(s*(.014+j*.081),-.023,-.184+.029*abs(j)),Vector3(.062,.067,.109),fur.lightened(.09),8,5)
		m.oval(Vector3(s*(.014+j*.081),-.076,-.19+.028*abs(j)),Vector3(.037,.013,.052),Color("824633"),7,4)

func build(r):
	var fur=r.paw_fur
	for side in [-1,1]:
		thighs.append(Hero.piece(r.pivot,["thigh",fur],thigh.bind(fur)))
		shins.append(Hero.piece(r.pivot,["shin",fur],shin.bind(fur)))
		r.feet.append(Hero.piece(r.pivot,["toes",fur,side],foot.bind(fur,side),Vector3(side*.18,ANKLE,0)))
		solve(r,r.feet.size()-1)

func advance(r,dt,speed,mode):
	var hanging=mode in ["climb","pull"]
	var jumping=mode in ["air","kick","swing","vault","dive","lift"]
	var walking=not (hanging or jumping or mode in ["slide","roll","dead"])
	var blend=1.-exp(-19.*dt)
	var moving=smoothstep(.04,2.5,speed) if walking else 0.
	weight=lerpf(weight,moving,blend)
	air=lerpf(air,float(jumping),blend)
	climb=lerpf(climb,float(hanging),blend)
	crouch=lerpf(crouch,float(r.sneaking or mode in ["crouch","slide"]),blend)
	fold=0.
	if mode=="roll":
		fold=smoothstep(0.,.22,r.phase)*(1.-smoothstep(.73,1.,r.phase))
	flight=clampf(r.travel.y/8.7,-1,1)
	if walking and speed>.01:
		var flat=Vector3(r.travel.x,0,r.travel.z)
		if flat.length_squared()<.001: flat=Vector3.FORWARD
		direction=direction.lerp(flat.normalized(),1.-exp(-28.*dt)) if weight>.08 else flat.normalized()
		# Longer bounds shorten the contact time. Keep the planted foot's
		# backward speed equal to the distance travelled over the floor.
		length=lerpf(.89,1.94,smoothstep(.2,5.2,speed))+.75*r.bound-.25*r.sneak
		stance=.47-.104*smoothstep(1.,5.,speed)-.081*r.bound
		r.stride+=TAU*speed*dt/length
	elif mode=="climb":
		# A stationary grip holds its last contacts, descending reverses them.
		var along=r.travel.y if absf(r.travel.y)>.05 else r.travel.x
		if absf(along)>.035: r.stride+=TAU*speed*dt*signf(along)/1.84
	r.stride=fposmod(r.stride,TAU)

func plant(r,i):
	var s=i*2-1
	var cycle=fposmod(r.stride/TAU-.5+stance*.5+i*.5,1.)
	var lift=0.
	var tilt=0.
	var distance=.5-cycle/stance
	if cycle>stance:
		var t=(cycle-stance)/(1.-stance)
		# The swing meets the ground with the same tangent at both ends.
		distance=smoothstep(0.,1.,t)-.5-((1.-stance)/stance)*t*(1.-t)*(1.-2.*t)
		lift=pow(sin(PI*t),1.45)
		tilt=-sin(TAU*t)*(.39+.24*r.bound)*lift
	var target=Vector3(s*(.183+.043*crouch),ANKLE,0)
	var step_dir=direction
	# Side steps land on the leading edge of the paw without crossing ankles.
	step_dir.x*=.56
	target+=step_dir*(distance*length*stance*weight)
	target.y+=lift*(.17+.11*r.bound-.065*r.sneak)*weight
	var n=r.ground_up
	if n.y>.5: target.y+=clampf(-(target.x*n.x+target.z*n.z)/n.y,-.125,.125)
	return Vector4(target.x,target.y,target.z,tilt*weight)

func pose(r,mode,dt):
	for i in 2:
		var s=i*2-1
		var point=plant(r,i)
		var ankle=Vector3(point.x,point.y,point.z)
		var tilt=point.w
		if air>.001:
			var reach=1.-smoothstep(-.93,-.25,flight)
			var knee=.5+.5*s
			var target=Vector3(.21*s,.14+.16*knee+.055*flight,.19-.34*knee+.11*flight)
			target=target.lerp(Vector3(.213*s,ANKLE+.019,-.075*s),reach)
			var pitch=lerpf(-.62+.78*knee,-.1,reach)
			if mode in ["vault","kick"]:
				target=Vector3(.24*s,.31,-.37*s)
				pitch=s*.63
			elif mode in ["dive","lift","swing"]:
				target=Vector3(.23*s,.175-.071*s,.25)
				pitch=-.67
			ankle=ankle.lerp(target,air)
			tilt=lerpf(tilt,pitch,air)
		if climb>.001:
			var h=sin(r.stride)*s
			var target=Vector3(.245*s,.24+h*.177,-.244+.079*maxf(0.,cos(r.stride)*s))
			if mode=="pull":
				var heave=smoothstep(.12,.68,r.phase)
				target=target.lerp(Vector3(.245*s,.33+.085*s,-.13-.18*s),heave)
				target=target.lerp(Vector3(.2*s,ANKLE,0),smoothstep(.68,1.,r.phase))
			ankle=ankle.lerp(target,climb)
			tilt=lerpf(tilt,.64+.27*h,climb)
		if mode=="slide":
			ankle=Vector3(.22*s,ANKLE+.03,-.41-.12*s)
			tilt=.57
		if fold>0:
			ankle=ankle.lerp(Vector3(.215*s,.32,.105+.09*s),fold)
			tilt=lerpf(tilt,-.84,fold)
		var foot=r.feet[i]
		var mix=1. if mode==previous and mode!="slide" else 1.-exp(-33.*dt)
		foot.position=foot.position.lerp(ankle,mix)
		foot.rotation=Vector3(lerpf(foot.rotation.x,tilt,mix),-.09*s,0)
		solve(r,i)
	previous=mode

func solve(r,i):
	var s=i*2-1
	var hip=r.body.transform*Vector3(.164*s,.465,.022)
	var ankle=r.feet[i].position
	var delta=ankle-hip
	var axis=delta.normalized()
	var front=Vector3(.37*s,0,-1).slide(axis).normalized()
	var knee=(ankle+hip)*.5+front*sqrt(maxf(.001,LINK*LINK-.25*delta.length_squared()))
	link(thighs[i],hip,knee)
	link(shins[i],knee,ankle)

func link(node,a,b):
	var delta=b-a
	var rotation=Basis(Quaternion(Vector3.DOWN,delta.normalized()))
	node.transform=Transform3D(rotation.scaled_local(Vector3(1,delta.length()/LINK,1)),a)
