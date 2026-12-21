extends RefCounted
var plates=[]
var blades=[]
const INK="231939"
const IVORY="fff0ad"

func build(actor,m,kind,tint):
	if kind in ["Wasp","Hornet"]:
		for i in 5:
			var r=.165+.092*sin(i*.83)
			m.oval(Vector3(0,.35,.17+i*.136),Vector3(r,r,.145),INK if i%2 else tint,10,5)
		m.beam(Vector3(0,.35,.78),Vector3(0,.09,1.24),.119,.003,INK)
		if kind=="Hornet":
			for i in [-1,0,1]:
				var a=Vector3(.155*i,.48,-.35)
				m.beam(a,a+Vector3(.06*i,.37-abs(i)*.1,-.24),.112,.01,"ffcd33")
	if kind=="Mantis":
		m.oval(Vector3(0,.55,-.29),Vector3(.33,.17,.23),"adde36")
		for s in [-1,1]:
			var arm=Carve.new()
			var elbow=Vector3(.24*s,.38,-.21)
			var point=elbow+Vector3(.08*s,-.16,-.67)
			arm.beam(Vector3.ZERO,elbow,.065,.105,tint)
			arm.beam(elbow,point,.138,.012,"cced55")
			for i in 4:
				var tooth=elbow.lerp(point,.12+i*.18)
				arm.beam(tooth,tooth+Vector3(0,-.205+i*.025,-.095),.061,.002,IVORY,5)
			blades.append(arm.attach(actor,Vector3(.16*s,.31,-.14)))
	if kind=="Centipede":
		for i in 8:
			var part=Carve.new()
			var r=.34-i*.021
			part.oval(Vector3.ZERO,Vector3(r,r*.8,.32),INK,9,5)
			part.oval(Vector3.UP*.085,Vector3(r*1.03,r*.72,.25),tint if i%2 else "c22f55",9,5)
			part.beam(Vector3.UP*.18,Vector3(0,.41-i*.015,.13),.094,.005,IVORY,6)
			for side in [-1,1]:
				var knee=Vector3((r+.2)*side,.02,.08)
				part.beam(Vector3.ZERO,knee,.07,.047,"ff8c24",5)
				part.beam(knee,knee+Vector3(.11*side,-.31,.19),.05,.004,"ffb22b",5)
			plates.append(part.attach(actor,Vector3(0,.29,.65+i*.34)))

func pose(t,mode):
	for arm in blades:
		arm.rotation.x=lerpf(arm.rotation.x,.94 if mode=="warn" else -.31,.32)
	for i in plates.size():
		plates[i].position.x=sin(t*7-i*.68)*(.075+i*.029)
		plates[i].rotation.z=.14*sin(t*11-i)
