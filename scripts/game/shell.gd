extends RefCounted
var hp=0.0
var max_hp=0
var plates=[]

func fit(unit,strength):
	hp=strength
	max_hp=strength
	for i in 3:
		var m=Carve.new()
		var p=Vector3(0,unit.mid*1.76,(i-1)*unit.mid*.61)
		m.oval(p,Vector3(.99,.47,.54)*unit.mid,"245475",9,4)
		for s in [-1,1]:
			var q=p+Vector3(s*.71,.24,0)*unit.mid
			m.beam(q,q+Vector3(-s*.19,.14,0),.08,.08,"ffca44",6)
		plates.append(m.attach(unit,Vector3.ZERO,38))

func absorb(unit,amount,confirmed_by_hud=false):
	var stopped=minf(hp,amount*.63)
	hp-=stopped
	var chipped=plates.size()>ceili(hp/max_hp*3)
	while plates.size()>ceili(hp/max_hp*3):
		var piece=plates.pop_back()
		piece.reparent(unit.raid)
		var tween=piece.create_tween()
		var dir=Vector3.LEFT if plates.size()%2 else Vector3.RIGHT
		tween.tween_property(piece,"position",piece.position+dir*1.18+Vector3.UP*.66,.18)
		tween.parallel().tween_property(piece,"rotation:z",dir.x*2.3,.18)
		tween.tween_property(piece,"scale",Vector3.ZERO,.21)
		tween.tween_callback(piece.queue_free)
	if chipped and not confirmed_by_hud and unit.position.distance_to(unit.raid.player.position)<24:
		unit.raid.sound.play("snap",.64)
	return amount-stopped
