extends SceneTree

class Ear:
	var player={"position":Vector3.ZERO,"hp":100}
	var profile={"data":{"sound_cues":false}}
	var outcome=""
	var wall=false
	var heard=[]
	var sound
	func blocked(_a,_b): return wall
	func at(clip,point,gain): heard.append([clip,point,gain])

func _initialize():
	var ear=Ear.new()
	ear.sound=ear
	var cues=preload("res://scripts/game/audio_cues.gd").new(ear)
	var p=Vector3.UP
	assert(cues.emit_at("step",p+Vector3.RIGHT*15,"leaves",.6))
	assert(ear.heard.size()==1 and cues.marks.is_empty())
	ear.profile.data.sound_cues=true
	assert(not cues.emit_at("shot",p+Vector3.RIGHT*56,"Rifle",1))
	assert(not cues.emit_at("shot",p+Vector3.RIGHT*15,"Sling",1))
	assert(cues.emit_at("shot",p+Vector3.RIGHT*55,"Rifle",1))
	ear.wall=true
	assert(not cues.emit_at("step",p+Vector3.RIGHT*15,"leaves",.6))
	assert(not cues.emit_at("shot",p+Vector3.RIGHT*28,"Rifle",1))
	assert(cues.emit_at("reload",p+Vector3.RIGHT*6,"reload",1))
	assert(ear.heard.back()[2]<.4)
	assert(cues.marks.size()==2 and ear.heard.size()==3)
	cues.tick(1)
	assert(cues.marks.is_empty())
	# A path blocked by a tree, a direct hit and a shot ending short
	# must never issue the passing cue.
	var a=Vector3(1,1,-2)
	var b=Vector3(1,1,2)
	cues.pass_by(a,b)
	ear.wall=false
	cues.pass_by(a-Vector3.RIGHT,b-Vector3.RIGHT)
	cues.pass_by(a,Vector3(1,1,-.2))
	assert(cues.marks.is_empty())
	for pellet in 8: cues.pass_by(a,b)
	assert(ear.heard.size()==4 and ear.heard.back()[0]=="whiz")
	for i in 8: cues.emit_at("step",p+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8)*8,"leaves",.5)
	assert(cues.marks.size()==5 and cues.marks.front().kind=="whiz")
	cues.tick(1)
	var bird=Node3D.new()
	for left in [30,11,11,10,6,3,2,1,0,30,11]: cues.approach(bird,left)
	assert(ear.heard.size()==16 and cues.marks.size()==1)
	bird.free()
	ear.sound=null
	print("PASS visual opt-in, range, muffling, occlusion, misses, mark priority and pickup cadence")
	quit()
