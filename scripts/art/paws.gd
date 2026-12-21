extends RefCounted

# Solve elbows in the torso's coordinates. Keep the arm pieces under the
# weapon socket so the outfit preview's existing stow switch hides them too.
const Hero=preload("res://scripts/art/hero.gd")
const Forest=preload("res://scripts/art/forest_gear.gd")
const Craft=preload("res://scripts/art/woodcraft.gd")
const LINK=.345
var upper=[]
var lower=[]
var hands=[]
var free=[0.,0.]
var reach=[Vector3.ZERO,Vector3.ZERO]
var reload_weight=0.
var cycle=0.
var cartridge=MeshInstance3D.new()
static var supplies={}

func build(rig):
	var fur=rig.paw_fur
	for s in [-1,1]:
		upper.append(Hero.piece(rig.arms,["upper_arm",fur],arm.bind(fur,true)))
		lower.append(Hero.piece(rig.arms,["forearm",fur],arm.bind(fur,false)))
		hands.append(Hero.piece(rig.arms,["paw",fur,s],paw.bind(fur,s)))
	cartridge.hide()
	rig.arms.add_child(cartridge)
	# Some shop and lobby models are displayed before their first pose tick.
	hold(0,rig.arms.transform,Vector3(-.075,-.026,-.31))
	hold(1,rig.arms.transform,Vector3(.048,-.051,-.101))

func arm(m,fur,shoulder):
	var r=.108 if shoulder else .088
	m.oval(Vector3.ZERO,Vector3.ONE*r,fur,8,4)
	m.beam(Vector3.ZERO,Vector3.DOWN*LINK,r,.081 if shoulder else .06,fur,8)

func paw(m,fur,s):
	m.oval(Vector3.ZERO,Vector3(.084,.105,.088),fur)
	for j in [-1,0,1]:
		m.oval(Vector3(-.054*s,.049*j,-.054),Vector3(.065,.036,.046),fur.lightened(.092),7,4)
	m.oval(Vector3(-.072*s,.016,.022),Vector3(.045,.058,.049),fur,8,4)

func supply(ammo):
	if supplies.has(ammo): return supplies[ammo]
	var m=Carve.new()
	match ammo:
		"Cells":
			m.beam(Vector3.DOWN*.105,Vector3.UP*.116,.065,.065,"41fbff")
			for s in [-1,1]:
				m.beam(Vector3.UP*.09*s,Vector3.UP*.125*s,.075,.075,"237aa6")
		"Cones": Craft.pinecone(m,Vector3.BACK*.105,.21,.087)
		"Arrows":
			m.beam(Vector3.BACK*.16,Vector3.FORWARD*.43,.015,.015,"c98540")
			m.beam(Vector3.FORWARD*.43,Vector3.FORWARD*.52,.056,.001,"ffa629")
			Forest.leaf(m,Vector3.ZERO,Vector3.BACK*.19,Vector3.UP*.051,"b6dc34")
		"Pebbles": m.oval(Vector3.ZERO,Vector3.ONE*.077,"989899",8,4)
		_: Forest.nut(m,Vector3.ZERO,.095,"ffac34")
	supplies[ammo]=m.bake()
	return supplies[ammo]

func link(node,a,b):
	var axis=b-a
	var rotation=Basis(Quaternion(Vector3.DOWN,axis.normalized()))
	node.transform=Transform3D(rotation.scaled_local(Vector3(1,axis.length()/LINK,1)),a)

func hold(i,socket,hand):
	var s=i*2-1
	var shoulder=Vector3(.293*s,.935,-.031)
	var delta=socket*hand-shoulder
	# Project the elbow pole onto the bend plane. Soft extension at the
	# limit keeps each paw planted on long grips and wide swings.
	# The support arm crosses the chest, so lead with that elbow
	# instead of taking a straight path through the front of the vest.
	var cross_body=smoothstep(.12,.43,-s*delta.x)
	var pole=Vector3(.8*s,-1.,.38-1.28*cross_body).slide(delta.normalized())
	var bend=maxf(.19*cross_body,sqrt(maxf(.004,LINK*LINK-.25*delta.length_squared())))
	var elbow=shoulder+delta*.5+pole.normalized()*bend
	var inverse=socket.affine_inverse()
	link(upper[i],inverse*shoulder,inverse*elbow)
	link(lower[i],inverse*elbow,hand)
	hands[i].position=hand

func contact(rig,mode,s,step):
	match mode:
		"climb":
			# Reach clear of the trunk on the upswing, press flat on the
			# downstroke. Counter the torso lean so the grips stay on bark.
			var lift=maxf(0.,-s*cos(rig.stride)*signf(rig.travel.y))
			return rig.body.transform.affine_inverse()*Vector3(s*(.4+.09*lift),1.16-.30*s*step,-.39+.14*lift)
		"pull":
			var press=smoothstep(.08,.78,rig.phase)
			return Vector3(.4*s,1.36-.87*press,-.35-.16*sin(PI*press))
		"roll":
			return Vector3(.34*s,1.05+.21*sin(PI*rig.phase),-.31)
		"dive": return Vector3(.43*s,1.43,-.37)
		"vault": return Vector3(.46*s,.83-.24*s,-.49)
		"swing": return Vector3(.28*s,1.54,-.28)
		"lift": return rig.body.transform.affine_inverse()*Vector3(.49*s,1.68,-.18)
		"throw": return Vector3(.44*s,1.15+.31*s,-.36)
		"land": return Vector3(.52*s,.56,-.29)
		_: return Vector3(s*(.78+.12*rig.spread),.96-clampf(rig.travel.y*.039,-.25,.21),.03)

func reload_hand(rig,grip,loading):
	var draw=smoothstep(.09,.35,cycle)
	var feed=smoothstep(.36,.66,cycle)
	var release=smoothstep(.74,.94,cycle)
	var ammo=Catalog.GUNS[rig.current].ammo
	# Pocket, chamber, seat the round, return to the foregrip.
	var pocket=rig.arms.transform.affine_inverse()*Vector3(-.38,.57,-.17)
	var port=Vector3(-.116,.018,-.218)
	if ammo in ["Arrows","Pebbles"]: port=Vector3(-.085,.16,-.1)
	elif ammo=="Cones": port=Vector3(-.085,-.12,-.36)
	elif ammo=="Cells": port=Vector3(-.15,.08,-.28)
	var hand=grip.lerp(pocket,draw).lerp(rig.gun.transform*port,feed)
	hand+=Vector3(-.11,-.05,-.23)*sin(PI*feed)
	hand=hand.lerp(grip,release)
	if loading and cycle>.3 and cycle<.67:
		cartridge.mesh=supply(ammo)
		var size=smoothstep(.3,.37,cycle)*(1.-smoothstep(.58,.67,cycle))
		cartridge.transform=Transform3D(rig.gun.basis.scaled(Vector3.ONE*maxf(.01,size)),hand+rig.gun.basis*Vector3(.086,.078,0))
		cartridge.show()
	return grip.lerp(hand,reload_weight)

func pose(rig,dt,mode,step,_angle,_travel):
	cartridge.hide()
	if rig.stowed: return
	if mode=="reload":
		cycle=clampf(rig.progress,0.,1.)
		reload_weight=1.
	else:
		reload_weight=maxf(0.,reload_weight-dt*10.)
	var lift=smoothstep(.015,.27,cycle)*(1.-smoothstep(.73,1.,cycle))*reload_weight
	var seat=sin(PI*smoothstep(.6,.76,cycle))*reload_weight
	var pump=step*rig.bound
	rig.gun.position=Vector3(-.146*lift,.05*lift+.04*seat,.019*lift-.084*pump)
	rig.gun.rotation=Vector3(.61*lift+.14*seat+.085*pump,.28*lift,-.88*lift)
	var socket=rig.arms.transform
	for i in 2:
		var s=i*2-1
		var grip=Vector3(-.075,-.026,-.31) if i==0 else Vector3(.048,-.051,-.101)
		if rig.axe.visible:
			# Choke up at the back of the haft during the wide wind-up.
			grip=Vector3(.02,-.03,-.254 if i==0 else -.032)
		else:
			grip=rig.gun.transform*grip
			if i==0 and reload_weight>0.: grip=reload_hand(rig,grip,mode=="reload")
		var opened=mode in ["climb","pull","swing","lift","roll","vault","throw","dive"]
		if i==0 and mode in ["air","land"] and not rig.axe.visible: opened=true
		if opened:
			var target=contact(rig,mode,s,step)
			reach[i]=target if free[i]==0. else reach[i].lerp(target,1.-exp(-40.*dt))
		free[i]=move_toward(free[i],float(opened),dt*13.)
		var blend=smoothstep(0.,1.,free[i])
		if blend>0.: grip=grip.lerp(socket.affine_inverse()*reach[i],blend)
		hold(i,socket,grip)
		hands[i].basis=rig.gun.basis if not rig.axe.visible else Basis.IDENTITY
		if blend>0.:
			var flat=Basis(Vector3.UP,-s*.74)
			hands[i].basis=hands[i].basis.slerp(socket.basis.inverse()*flat,blend)
