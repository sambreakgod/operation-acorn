extends RefCounted
const F=preload("res://scripts/art/fauna.gd")

# Curved leaf lobes on both sides of an arched spar, with exposed leaf veins.
static func build():
	var m=Carve.new()
	for s in [-1,1]:
		var root=Vector3(s*.118,.147,.177)
		var tip=Vector3(s*1.83,.417,.245)
		var spar=[]
		for i in 6:
			spar.append(root.lerp(tip,i*.2)+Vector3.UP*.149*sin(i*.6283))
		F.sweep(m,spar,[.051,.044,.043,.034,.029,.014],"89502a")
		for d in [-1,1]:
			var last=root
			for j in 5:
				var a=spar[j]
				var b=spar[j+1]
				var lobe=sin(PI*(j+.55)/5)
				var width=(.724 if d<0 else .91)*pow(lobe,.54)
				var point=a.lerp(b,.81)+Vector3(.178*s,-width*.319,d*width)
				var notch=b+Vector3(.088*s,-width*.195,d*width*.647) if j<4 else tip
				var ridge=a.lerp(point,.54)+Vector3.UP*.135
				var rim=[a,last,last.lerp(point,.59)+Vector3(0,.036,d*.081),point,notch,b]
				for i in rim.size():
					var colour=["73b724","97d637","8dcc2d","66b72c","459739","46983b"][i]
					m.tri(ridge,rim[i],rim[(i+1)%rim.size()],colour)
				F.sweep(m,[a,ridge,point],[.019,.014,.004],"dcf36d",5)
				last=notch
		var hand=Vector3(.482*s,-.201,.033)
		m.beam(root,hand,.029,.028,"67381f",6)
		m.beam(hand,spar[2],.031,.023,"a16029",6)
		for j in 5:
			var p=hand.lerp(spar[2],.112+j*.051)
			m.beam(p,p.lerp(spar[2],.043),.039,.038,"f1c376",6)
		m.beam(Vector3.ZERO,root,.056,.049,"794226",6)
		m.oval(root,Vector3.ONE*.066,"e69c31",7,5)
	return m
