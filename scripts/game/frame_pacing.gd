extends RefCounted

# Only the 3D buffer changes. Keep the HUD at native size and the simulation
# at a fixed 60 Hz even when the display can't keep up.
var ceiling=1.0
var scale=1.0
var goal=60
var elapsed=0.0
var frames=0
var stable=0
var delay=0.0
# Temporary decorative quality reduction. Never written to the profile.
var economy=0
var slow=0

func defaults(data,restored):
	var opts=data.options
	if not restored:
		opts.merge({"Resolution":70,"Shadows":0,"FPS":60},true)
	elif not data.get("smooth_defaults",false) and opts.Resolution==70 and opts.Shadows==0 and opts.FPS==30:
		# Migrate the old phone preset once. A later choice of 30 stays saved.
		opts.FPS=60
	data.smooth_defaults=true

func configure(opts):
	ceiling=clampf(opts.Resolution*.01,.5,1.0)
	scale=ceiling
	goal=opts.FPS
	economy=0
	restart()

func restart():
	delay=1.0
	stable=0
	slow=0
	frames=0
	elapsed=0.0

func sample(dt):
	# Exclude scene startup, app switches, and isolated long stalls.
	if dt<=0 or dt>.20:
		restart()
		return false
	if delay>0:
		delay-=dt
		return false
	frames+=1
	elapsed+=dt
	if elapsed<1.5: return false
	var ratio=frames/(elapsed*goal)
	frames=0
	elapsed=0.0
	# Sustained moderate misses trigger after two windows; severe drops
	# react immediately. Recovery takes longer to avoid quality oscillation.
	var old=scale
	var old_economy=economy
	stable=stable+1 if ratio>.955 else 0
	slow=slow+1 if ratio<.89 else 0
	if ratio<.80 or slow>=2:
		if scale>maxf(.5,ceiling-.2)+.001:
			scale=maxf(maxf(.5,ceiling-.2),scale-.1)
		elif economy<2:
			economy+=1
		elif scale>.501:
			scale=maxf(.5,scale-.1)
	elif stable>=8:
		if scale<ceiling-.001:
			scale=minf(ceiling,scale+.1)
		elif economy>0:
			economy-=1
	if is_equal_approx(old,scale) and old_economy==economy: return false
	restart()
	return true
