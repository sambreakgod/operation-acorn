extends RefCounted
# Swept silhouettes, baked into the actor's existing colour surface.
const INK="251733"
const HONEY="ffb525"
const MILK="fff2c8"

static func sweep(m,points,radii,col,sides=7):
	var rings=[]
	var x=Vector3.ZERO
	for i in points.size():
		var axis=(points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]).normalized()
		if i==0:
			x=axis.cross(Vector3.UP if absf(axis.y)<.9 else Vector3.RIGHT).normalized()
		else:
			x=x.slide(axis).normalized()
		var z=x.cross(axis)
		var ring=[]
		for j in sides:
			var a=TAU*j/sides
			ring.append(points[i]+(x*cos(a)+z*sin(a))*radii[i])
		rings.append(ring)
	m.skin(rings,col,.025)

# Directional catchlights keep a pair of pupils looking at the same target.
static func eye(m,p,r,s,iris,slit=false,friendly=false):
	var scale=Vector3.ONE*r
	m.oval(p,scale*Vector3(1.04,1.13,.88),INK,10,6)
	m.oval(p+Vector3(0,0,-.21)*r,scale*Vector3(.94,1.02,.81),MILK if friendly else iris,10,6)
	var center=p+Vector3(-s*.10,-.05,-.74)*r
	if friendly:
		m.oval(center,scale*Vector3(.74,.89,.37),iris,10,5)
	m.oval(center+Vector3.FORWARD*.14*r,scale*Vector3(.27 if slit else .57,.77,.36),"180f27",9,6)
	m.oval(center+Vector3(-.15,.36,-.43)*r,scale*.215,"ffffff",7,4)
	m.oval(center+Vector3(.22,-.18,-.47)*r,scale*.09,"fff6d2",5,3)

static func brow(m,p,r,s,col):
	sweep(m,[p+Vector3(-.94*s,.26,-.96)*r,p+Vector3(-.41*s,.56,-1)*r,
		p+Vector3(.58*s,1.03,-.71)*r,p+Vector3(1.43*s,1.28,-.19)*r],
		[.04*r,.25*r,.32*r,0.0],col)

# A convex vane with a lifted spine, curved tip and one continuous leading edge.
static func feather(m,base,tip,width,colour):
	var axis=tip-base
	var side=Vector3.UP.cross(axis).normalized()*width
	var rings=[]
	for sample in [Vector2(0,0),Vector2(.3,.89),Vector2(.66,1),Vector2(.92,.51),Vector2(1,0)]:
		var mid=base+axis*sample.x+Vector3.UP*width*sin(sample.x*PI)*.55
		var edge=side*sample.y
		var ridge=Vector3.UP*width*sample.y
		rings.append([mid-edge,mid-edge*.55+ridge*.31,mid+ridge*.46,mid+edge*.64+ridge*.29,
			mid+edge,mid-ridge*.34])
	m.skin(rings,colour,.07)
