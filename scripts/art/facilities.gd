class_name Facilities
extends RefCounted

# Permanent construction uses stored resources. Each fixture fits one local mount.
const PLANS={
	"Courier loft":[90,"Amber",1,"Extend the village vault rush by 90 seconds each raid."],
	"Medical room":[52,"Scrap",3,"Receive a second issued dressing on every raid."],
	"Armoury":[75,"Battery",1,"Supply cases yield 25% more ammunition."],
	"Bird perch":[85,"Cap",3,"Captain Beak pays 10 acorns per safe return."],
	"Trophy room":[95,"Royal jelly",1,"Earn an extra 40 XP for each Queen kill."]
}
const MOUNTS={"Courier loft":Vector3(-2.3,0,-1.65),"Medical room":Vector3(-.73,0,-1.8),"Armoury":Vector3(2.95,0,-2.15),
	"Bird perch":Vector3(2.66,0,.31),"Trophy room":Vector3(.59,0,-2.41)}

static func build(home,rooms):
	for room in rooms:
		var fixture=Carve.new()
		match room:
			"Courier loft":
				loft(fixture,Vector3.ZERO)
			"Medical room":
				fixture.block(Vector3.UP*.65,Vector3(1.24,1.29,.6),"702d26")
				fixture.block(Vector3.UP*1.33,Vector3(1.33,.119,.66),"b08c5c")
				for side in [-1,1]:
					fixture.block(Vector3(.524*side,.65,.311),Vector3(.116,1.295,.069),"b56834")
				fixture.beam(Vector3(0,.82,.307),Vector3(0,.82,.337),.384,.36,"de412c",12)
				for d in [Vector3(.15,.55,.03),Vector3(.55,.15,.03)]:
					fixture.block(Vector3(0,.82,.347),d,"ffeabd")
				for i in 4:
					var p=Vector3(.25*i-.36,1.38,.06)
					fixture.beam(p,p+Vector3.UP*.21,.08,.072,"1eabb0" if i%2 else "e45544")
					fixture.beam(p+Vector3.UP*.063,p+Vector3.UP*.134,.081,.077,"ffe7b9")
					fixture.beam(p+Vector3.UP*.21,p+Vector3.UP*.268,.038,.034,"f8d397")
			"Armoury":
				for side in [-1,1]:
					var p=Vector3(.56*side,0,0)
					fixture.beam(p,p+Vector3.UP*1.92,.078,.058,"533029")
				for j in 4:
					var p=Vector3(0,.46+j*.381,.06)
					fixture.block(p,Vector3(1.48,.19,.116),"a5714c")
					fixture.block(p+Vector3(-.26,0,.12),Vector3(.51,.146,.138),"26362e")
					fixture.beam(p+Vector3(0,0,.12),p+Vector3(.63,0,.12),.054,.049,"444148")
					fixture.block(p+Vector3(-.31,-.09,.12),Vector3(.091,.222,.11),"d48734")
			"Bird perch":
				fixture.beam(Vector3.ZERO,Vector3.UP*1.48,.094,.054,"70432b")
				fixture.beam(Vector3(-.34,1.45,0),Vector3(.34,1.45,0),.061,.062,"d0934d")
				for j in 3:
					var rim=Vector3.UP*(1.411+.04*j)
					fixture.beam(rim,rim+Vector3.UP*.04,.242+j*.045,.271+j*.045,"e7913b" if j%2 else "9b5628",10)
				for j in 7:
					var twig=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/7)
					fixture.beam(twig*.143+Vector3.UP*1.429,twig*.418+Vector3.UP*1.58,.05,.026,"ffbf62",6)
				var bird=preload("res://scenes/bird.tscn").instantiate()
				home.add_child(bird)
				bird.position=MOUNTS[room]+Vector3.UP*1.69
				bird.rotation.y=2.35
				bird.scale=Vector3.ONE*.17
			"Trophy room":
				fixture.beam(Vector3.ZERO,Vector3.UP*1.27,.37,.271,"483130")
				fixture.beam(Vector3.UP*1.27,Vector3.UP*1.39,.415,.415,Woodland.BRASS)
				fixture.oval(Vector3.UP*1.71,Vector3(.28,.37,.28),Woodland.BRASS)
				fixture.oval(Vector3.UP*1.91,Vector3(.306,.172,.306),"ba702e")
				fixture.beam(Vector3.UP*1.95,Vector3(.102,2.21,0),.067,.039,Woodland.BRASS)
		fixture.attach(home,MOUNTS[room])

static func loft(m,p):
	m.beam(p,p+Vector3.UP*1.28,.107,.09,"83402b")
	m.block(p+Vector3.UP*1.55,Vector3(.92,.83,.72),"ffac35")
	for side in [-1,1]:
		m.block(p+Vector3(side*.275,2.11,0),Vector3(.74,.14,.98),"09aa90",Vector3(0,0,-side*.56))
	m.beam(p+Vector3(0,1.64,.344),p+Vector3(0,1.64,.375),.276,.258,"8e472d",12)
	m.oval(p+Vector3(0,1.64,.381),Vector3(.23,.23,.034),"462739")
	m.beam(p+Vector3(0,1.35,.36),p+Vector3(0,1.35,.7),.055,.043,"702d26")
