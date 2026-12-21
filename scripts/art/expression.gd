extends RefCounted

# One pivot for both eyes. Lids close around the eye line, not the skull.
var eyes
var brows=[]
var whiskers
var blink=0.0
var focus=0.0
var surprise=0.0

func build(head):
	var m=Carve.new()
	var whisk=Carve.new()
	for s in [-1,1]:
		m.oval(Vector3(s*.213,.012,-.315),Vector3(.12,.15,.084),"361c26",14,9,.17*s)
		m.oval(Vector3(s*.217,-.007,-.354),Vector3(.091,.117,.049),"b46326",14)
		m.oval(Vector3(s*.209,.012,-.377),Vector3(.073,.098,.035),"191326",14)
		m.oval(Vector3(s*.187,.063,-.409),Vector3(.033,.039,.014),"fffdf4")
		m.oval(Vector3(s*.236,-.033,-.411),Vector3(.015,.017,.007),"ffe7a8",6,4)
		var brow=Carve.new()
		brow.beam(Vector3(-s*.098,0,-.042),Vector3(s*.013,.018,.001),.025,.032,"542038",7)
		brow.beam(Vector3(s*.013,.018,.001),Vector3(s*.107,.008,.064),.032,.006,"542038",7)
		brows.append(brow.attach(head,Vector3(s*.21,.159,-.345)))
		for j in 3:
			var root=Vector3(s*.21,-.112-.019*j,-.394)
			whisk.beam(root,root+Vector3(s*(.34-j*.03),.085-j*.068,.022),.006,.001,"572638",4)
			whisk.oval(Vector3(s*(.135+j*.028),-.114-.017*(j%2),-.476+.017*j),Vector3.ONE*.009,"ad6c3d",6,3)
	eyes=m.attach(head)
	whiskers=whisk.attach(head)

func pose(dt,t,mode,sting):
	var phase=fposmod(t,8.4)
	var lid=minf(absf(phase-2.86),minf(absf(phase-6.8),absf(phase-7.08)))
	blink=1-smoothstep(.012,.088,lid)
	focus=lerpf(focus,float(mode in ["aim","strike","sprint","crouch"]),1-exp(-12*dt))
	surprise=lerpf(surprise,float(mode in ["air","lift","swing"]),1-exp(-11*dt))
	eyes.scale.y=maxf(.055,(1-blink)*(1-.12*focus+.07*surprise-.66*sting)) if mode!="dead" else .05
	whiskers.rotation.z=.022*sin(6*t)+.014*cos(17*t)
	for i in 2:
		var s=2*i-1
		brows[i].rotation.z=s*(.14+.32*focus-.28*sting-.26*surprise+.1*sin(t*2+i))
		brows[i].position.y=.16-.025*focus+.028*surprise+.011*blink+.009*sin(t*2.1+i)
