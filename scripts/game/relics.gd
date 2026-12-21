extends RefCounted

# Gold rounds jump once to a second visible enemy. Ion blasts interrupt
# nearby attacks, including on the primary target if it survives.
static func strike(raid,bullet,point,direct):
	if not bullet.friendly: return
	match bullet.get("effect",""):
		"thorn":
			if direct is Enemy and not direct.dead:
				direct.snared=maxf(direct.snared,.18 if direct.elite or direct.boss else .65)
				direct.windup=0
				direct.charge=0
				direct.dart_warning=0
				raid.sound.play("snap",.47)
		"arc":
			if not direct is Enemy: return
			var next=null
			var best=7.0
			for unit in raid.enemies:
				if unit==direct or unit.dead: continue
				var distance=point.distance_to(unit.center())
				if distance>=best or raid.blocked(point,unit.center()): continue
				next=unit
				best=distance
			if next:
				var beam=raid.tracer(point,(next.center()-point).normalized(),best)
				var fade=raid.create_tween()
				fade.tween_property(beam,"scale",Vector3(.01,.01,best),.19)
				fade.tween_callback(raid.recycle.bind(beam))
				raid.damage(next,bullet.power*.52,bullet.start,true,false,bullet.get("weapon","Royal"))
				raid.burst(next.center())
				raid.sound.play("Blaster",.34)
		"pulse":
			for unit in raid.enemies:
				if unit.dead or point.distance_to(unit.center())>bullet.blast: continue
				if raid.blocked(point,unit.center()): continue
				unit.snared=maxf(unit.snared,.48 if unit.boss else 1.65)
				unit.charge=0
				unit.windup=0
				unit.dart_warning=0
			raid.flash.position=point
			raid.flash.light_color=Color("83fbff")
			raid.flash.light_energy=9
