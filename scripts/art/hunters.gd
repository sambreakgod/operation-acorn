extends RefCounted
const F=preload("res://scripts/art/fauna.gd")
var plates=[]
var blades=[]

func build(parts,m,kind,tint):
	if kind in ["Wasp","Hornet"]:
		var hornet=kind=="Hornet"
		var scale=1.13 if hornet else 1.0
		for i in 6:
			var r=(.125+.127*sin(i*.61))*scale
			var p=Vector3(0,.38-.005*i*i,.139+i*.122)
			m.oval(p,Vector3(r,r,.151),F.INK if i%2 else tint,12,6)
			if i%2==0:
				m.oval(p+Vector3.UP*r*.95,Vector3(.079,.032,.076),"ffe27c",7,4)
		F.sweep(m,[Vector3(0,.274,.72),Vector3(0,.202,.87),Vector3(0,-.085,1.126)],
			[.115,.078,0],F.INK)
		if hornet:
			for s in [-1,1]:
				var p=Vector3(.209*s,.39,-.104)
				m.oval(p,Vector3(.148,.192,.213),"772939")
				m.oval(p+Vector3.UP*.063,Vector3(.16,.163,.218),"d54b26")
				m.beam(p+Vector3.UP*.117,p+Vector3(.117*s,.282,.105),.082,0,F.HONEY)
			m.beam(Vector3(0,.63,-.407),Vector3(0,.866,-.678),.117,0,F.HONEY)
	if kind=="Mantis":
		for s in [-1,1]:
			var arm=Carve.new()
			var elbow=Vector3(.272*s,.37,-.17)
			var wrist=elbow+Vector3(.096*s,-.055,-.386)
			var point=elbow+Vector3(-.021*s,-.304,-.657)
			F.sweep(arm,[Vector3.ZERO,elbow*.47,elbow],[.066,.051,.105],"298046")
			F.sweep(arm,[elbow,wrist.lerp(elbow,.51)+Vector3.UP*.039,wrist,point],
				[.118,.133,.085,0],"bef353",9)
			arm.oval(elbow,Vector3.ONE*.112,"488f2b",8,5)
			for i in 4:
				var tooth=elbow.lerp(wrist,.17+i*.238)
				arm.beam(tooth,tooth+Vector3(0,-.243+i*.026,-.084),.062,0,F.MILK,5)
			parts.append(["blade",arm.bake(),Vector3(.158*s,.351,-.133)])
	if kind=="Centipede":
		for i in 8:
			var part=Carve.new()
			var r=.34-i*.021
			part.oval(Vector3.ZERO,Vector3(r,r*.8,.32),"721936",10,5)
			part.oval(Vector3.UP*.069,Vector3(r*1.057,r*.75,.277),"ff8c1b",10,5)
			part.oval(Vector3(0,.094,-.037),Vector3(r*1.057,r*.79,.237),tint if i%2 else "cd2326",10,6)
			part.beam(Vector3.UP*.18,Vector3(0,.443-i*.015,.148),.09,0,F.HONEY,6)
			for s in [-1,1]:
				var knee=Vector3((r+.157)*s,.018,.054)
				F.sweep(part,[Vector3.ZERO,knee,knee+Vector3(.114*s,-.189,.081),knee+Vector3(.086*s,-.31,.222)],
					[.079,.062,.046,0],"ffb22b",6)
				if i==7:
					F.sweep(part,[Vector3.ZERO,Vector3(.18*s,.126,.236),Vector3(.249*s,.324,.364)],
						[.081,.056,0],F.INK)
			parts.append(["plate",part.bake(),Vector3(0,.29,.39+i*.34)])

func pose(t,mode):
	for arm in blades:
		arm.rotation.x=lerpf(arm.rotation.x,.94 if mode=="warn" else -.31,.32)
	for i in plates.size():
		plates[i].position.x=sin(t*7-i*.68)*(.075+i*.029)
		plates[i].rotation.z=.14*sin(t*11-i)
