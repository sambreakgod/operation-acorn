class_name FieldSound
extends Node

# Short enveloped, pitch-swept pulses and filtered noise. No external samples.
const TONES={
	# Layered environmental clips specify only their length in seconds.
	"leaves":[.19],"crate":[.31],"whiz":[.18],"eagle":[.71],
	"rustle":[.29,96,-63,.91],"paws":[.18,151,-94,.56],
	"skitter":[.19,756,-517,.62],"wings":[.48,143,38,.16],
	"hoot":[.75,442,-170,.04],"hiss":[.54,629,-230,.93],"growl":[.58,122,-56,.39],
	"zip":[.34,738,-591,.45],
	"Thorn":[.34,616,-511,.37],
	"rush":[.42,222,-156,.91],"scramble":[.14,168,-81,.81],"land":[.24,103,-70,.55],
	"swing":[.22,310,-220,.85],"chop":[.19,156,-114,.38],
	"thunder":[2.34,74,-46,.59],
	"boom":[.84,119,-96,.54],
	"ping":[.11,1430,540,.04],"confirm":[.29,829,362,.08],"snap":[.18,214,-147,.55],
	"Bow":[.27,347,-204,.22],"Launcher":[.51,174,-153,.5],"Blaster":[.29,946,-860,.045],
	"Tactical":[.1,182,-126,.78],"Precision":[.68,112,-80,.78],"Cannon":[.85,518,-457,.31],
	"call":[1.42,770,760,.02],"boss":[1.68,98,-60,.28],"step":[.124,92,-44,.73],
	"click":[.067,505,-271,.16],"loot":[.36,490,604,.03],"reload":[.56,281,-131,.57],
	"Sling":[.18,497,-419,.15],"Rifle":[.15,144,-87,.73],"Pistol":[.24,229,-170,.66],
	"Scatter":[.42,118,-84,.85],"Royal":[.39,407,-360,.57],"hurt":[.21,147,-110,.37],
	"buzz":[.47,119,130,.43],"hit":[.083,1002,-650,.3],
	"rain":[4.0,0,0,1.0],"day":[4.0,1450,320,.55],"night":[4.0,2900,180,.38],
	# Short scored cues. Each strike is [delay, length, start Hz, end Hz, gain].
	# The regular body hit uses the existing dry wood tick in woodland.res.
	"armour":[[0,.095,785,714,.71],[0,.062,1984,1850,.32]],
	"break":[[0,.071,1125,301,.8],[.016,.057,2530,1640,.51],[.043,.093,1360,520,.59]],
	"headshot":[[0,.069,1360,1230,.63],[.013,.12,1864,1864,.56]],
	"down":[[0,.109,690,619,.73],[.061,.146,469,412,.72]],
	"kill":[[0,.106,622,622,.72],[.053,.112,932,932,.63],[.109,.165,1244,1244,.55]]
}
var spatial=[]
var cursor=0
var streams={}
var voices=[]
var loops=[]
var next=0

func _ready():
	var file="res://assets/woodland.res"
	if ResourceLoader.exists(file): streams=load(file).clips.duplicate()
	for key in TONES:
		if not streams.has(key): streams[key]=synth(key,TONES[key])
	for i in 8:
		var speaker=AudioStreamPlayer3D.new()
		add_child(speaker)
		speaker.max_db=-5
		speaker.panning_strength=1.32
		spatial.append(speaker)
	for i in 12:
		var voice=AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	for id in ["day","night","rain"]:
		var voice=AudioStreamPlayer.new()
		add_child(voice)
		voice.stream=streams[id]
		voice.volume_db=-35
		if AudioServer.get_driver_name()!="Dummy": voice.play()
		loops.append(voice)
	blend(0)

func blend(night,rain=0.0):
	loops[2].volume_db=linear_to_db(maxf(.0001,rain)) - 10
	loops[0].volume_db=-22-night*40
	loops[1].volume_db=-62+night*40

func play(key,gain=1.0):
	if AudioServer.get_driver_name()=="Dummy": return
	_play_voice(key,gain,randf_range(.944,1.057))

func impact(cue):
	if AudioServer.get_driver_name()=="Dummy": return
	# Fixed pitches make a descending down and a rising elimination recognisable.
	if cue=="hit" or cue=="armour":
		_play_voice(cue,.72 if cue=="hit" else .81,randf_range(.97,1.03))
	else:
		_play_voice(cue,.88,1.0)
		if cue=="break": _play_voice("snap",.48,1.22)
		if cue=="headshot": _play_voice("hit",.42,.78)

func _play_voice(key,gain,pitch):
	var voice=voices[next]
	next=(next+1)%voices.size()
	voice.stream=streams[key]
	voice.pitch_scale=pitch
	voice.volume_db=linear_to_db(gain)-9
	voice.play()

func at(key,point,gain=.65):
	if AudioServer.get_driver_name()=="Dummy": return
	_play_at(key,point,gain,randf_range(.93,1.06))

func _play_at(key,point,gain,pitch):
	# Use a free voice first, falling back to round robin at saturation.
	for i in spatial.size():
		if not spatial[cursor].playing: break
		cursor=(cursor+1)%spatial.size()
	var speaker=spatial[cursor]
	cursor=(cursor+1)%spatial.size()
	speaker.stop()
	speaker.stream=streams[key]
	# Godot also fades linearly to max_distance. Leave room past 55 m
	# for distant gunfire and passing eagles, keeping footsteps local.
	var carries=key=="eagle" or key in Catalog.GUNS
	speaker.unit_size=11.0 if carries else 5.0
	speaker.max_distance=80.0 if carries else 34.0
	speaker.global_position=point
	speaker.reset_physics_interpolation()
	speaker.pitch_scale=pitch
	speaker.volume_db=linear_to_db(gain)-8
	speaker.play()

func synth(key,cfg):
	var s=AudioStreamWAV.new()
	s.format=AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate=22050
	if cfg.size()==1:
		s.data=_foley(key,cfg[0],s.mix_rate)
		return s
	if cfg[0] is Array:
		s.data=_strikes(cfg,s.mix_rate)
		return s
	var n=int(cfg[0]*s.mix_rate)
	var buf=PackedByteArray()
	buf.resize(2*n)
	var firearm=key in ["Pistol","Rifle","Precision","Tactical","Launcher","Royal","Scatter"]
	var heavy=key in ["Scatter","Launcher","Precision"]
	var phase=0.0
	var noise=0.0
	for i in n:
		var f=float(i)/n
		var a=min(f*90,1)*pow(1-f,2.4)
		var hz=cfg[1]+cfg[2]*f
		if key=="rush": a=pow(sin(f*PI),1.4)*.6
		if key=="call":
			a=pow(abs(sin(f*PI*3)),.7)*(1-f*.62)
			hz+=sin(f*26)*221
		if key=="reload": a=pow(abs(sin(f*PI*2)),7)
		if key in ["day","night"]:
			a=.24*pow(max(0,sin(f*TAU*5)),18)*pow(sin(f*PI*2),2)
			hz+=sin(f*TAU*14)*170
		phase+=TAU*hz/s.mix_rate
		noise=lerp(noise,randf_range(-1,1),.44 if key=="rain" else (.086 if cfg[0]>3 else .76))
		var value=lerp(sin(phase)*a,noise*(.8 if cfg[0]>3 else a),cfg[3])
		if key=="skitter" or key=="zip": value*=pow(abs(sin(f*PI*(4 if key=="skitter" else 16))),3)
		if key=="wings": value=(value+.26*sin(phase*2))*sin(f*PI)*(.64+.32*sin(f*59))
		if key=="hoot": value=sin(phase)*pow(abs(sin(f*TAU)),.6)*.64
		if key=="growl": value=tanh((value+sin(phase*.47))*(1+.5*sin(f*88)))
		if key=="hiss": value=noise*sin(PI*f)
		if key=="confirm":
			value=sin(phase)*.52*a+sin(phase*1.5)*sin(PI*f)*.36+noise*exp(-f*38)*.42
		if key=="thunder":
			var roll=.63+.26*cos(42*f)+.11*sin(115*f)
			value=(sin(phase)*.53+noise*.48)*roll*a
		if key in ["Bow","Sling","Blaster","Cannon"]:
			var sec=float(i)/s.mix_rate
			value+=.56*sin(TAU*(99*sec+.38*(1-exp(-sec*80))))*exp(-sec*36)
			value+=noise*.52*exp(-sec*76)
		if firearm:
			# Layer a short crack, resonant body and delayed mechanical clack.
			var t=float(i)/s.mix_rate
			value=noise*.78*exp(-t*31)+sin(phase)*.59*exp(-f*5)
			value+=sin(phase*.53)*.27*exp(-f*3)
			if f>.53: value+=noise*.32*exp(-38*(f-.53))
			# Short low-frequency pressure pulse and a quieter woodland reflection.
			var pitch=69.0 if heavy else 116.0
			value+=sin(TAU*(pitch*t+.65*(1-exp(-t*98))))*exp(-t*(19 if heavy else 38))*.61
			var delay=.091 if heavy else .049
			if t>delay: value+=noise*.26*exp(-(t-delay)*17)
			value=tanh(1.45*value)*(1-f*f)
		elif key=="Sling" or key=="Bow":
			value+=.34*sin(phase*2.03)*exp(-f*9)+.3*noise*exp(-f*22)
			value=tanh(value)
		elif key in ["Blaster","Cannon"]:
			value=tanh(value+sin(phase*1.51)*.45*exp(-f*3))
		buf.encode_s16(2*i,clampi(int(value*26900),-32768,32767))
	s.data=buf
	if cfg[0]>3:
		s.loop_mode=AudioStreamWAV.LOOP_FORWARD
		s.loop_end=n
	return s

# Render once per missing clip. A private seed keeps noise independent of
# the match and makes the offline bank and live fallback sound identical.
func _foley(key:String,seconds:float,rate:int):
	const KNOCKS=[.085,.162]
	var buf=PackedByteArray()
	var n=roundi(seconds*rate)
	buf.resize(n*2)
	var rng=RandomNumberGenerator.new()
	rng.seed=key.hash()
	var phase=0.0
	var low=0.0
	for i in n:
		var t=float(i)/rate
		var white=rng.randf_range(-1,1)
		low=lerpf(low,white,.14)
		var bright=white-low
		var v=0.0
		match key:
			"leaves":
				# Soft paw strike followed by several crisp, irregular snaps.
				var crunch=exp(-t*25)+.71*exp(-absf(t-.043)*93)+.46*exp(-absf(t-.081)*132)
				v=.56*sin(TAU*(174-436*t)*t)*exp(-t*31)+bright*crunch+low*.51*exp(-t*12)
			"crate":
				# A small metallic catch releases, then the hollow lid knocks twice.
				v=(.49*sin(TAU*1347*t)+.3*sin(TAU*2096*t)+.71*bright)*exp(-t*59)
				for onset in KNOCKS:
					var u=t-onset
					if u<0: continue
					var wood=.75*sin(TAU*212*u)+.42*sin(TAU*369*u)
					v+=(wood*exp(-u*28)+white*exp(-u*141))*(1.0 if onset<.1 else .52)
			"whiz":
				# Pitch falls rapidly as the round passes the listener.
				phase+=TAU*lerpf(1810,478,smoothstep(.035,.11,t))/rate
				var air=.5*sin(phase)+.21*sin(phase*1.99)+.49*bright
				v=air*exp(-absf(t-.064)*24)
			"eagle":
				# Two broad downstrokes underneath a rising then falling cry.
				var flap=sin(PI*clampf(t/.53,0,1)*2)
				v=flap*flap*(low*1.32+.13*bright)
				var f=clampf((t-.15)/.56,0,1)
				var hz=997+835*smoothstep(0,.16,f)-1112*pow(f,1.5)+35*sin(79*f)
				phase+=TAU*hz/rate
				var cry=.38*sin(phase)+.16*sin(2*phase)+.07*sin(3*phase)+.08*bright
				v+=cry*smoothstep(0,.14,f)*(1-smoothstep(.28,1,f))
		var fade=minf(1.0,t*1000.0)*minf(1.0,(n-1-i)*150.0/rate)
		buf.encode_s16(2*i,roundi(28700*tanh(v)*fade))
	return buf

# Used once for missing clips at startup, or offline by tools/bake_audio.gd.
# Mix the strikes into a single clip so a busy firefight uses one voice per cue.
func _strikes(score,rate):
	var samples=PackedFloat32Array()
	for note in score:
		var start=roundi(note[0]*rate)
		var count=roundi(note[1]*rate)
		if start+count>samples.size(): samples.resize(start+count)
		var phase=0.0
		for i in count:
			var f=float(i)/count
			var envelope=minf(1.,i*1000./rate)*(1.-f)*(1.-f)
			phase+=TAU*lerpf(note[2],note[3],f)/rate
			var ring=sin(phase)+.28*sin(phase*2.47)*envelope
			samples[start+i]+=note[4]*ring*envelope
	var buf=PackedByteArray()
	buf.resize(samples.size()*2)
	for i in samples.size():
		buf.encode_s16(2*i,roundi(29000*tanh(samples[i])))
	return buf

func _exit_tree():
	for player in loops+voices+spatial:
		player.stop()
		player.stream=null
