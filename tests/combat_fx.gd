extends SceneTree

const FX=preload("res://scripts/art/combat_fx.gd")

func _initialize():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.profile=Profile.new()
	game.profile.path="user://combat-fx-test.json"
	game.deploy()
	game.set_physics_process(false)
	var r=game.raid
	var fx=r.fx
	var p=r.player
	var at=Vector3(0,81,0)
	var b=fx.batches
	var wall=r.barricades.place(r.forest,at-Vector3.UP*.8,true)
	await physics_frame
	fx.tick(5.)
	assert(fx.get_child_count()==FX.LIMITS.size())
	var gun=Catalog.GUNS.Pistol
	p.weapon="Pistol"
	p.model.equip(p.weapon)
	p.model.show()
	var origin=at+Vector3.BACK*4.
	r.volley(p,origin,at,gun,0.)
	assert(r.bullets.size()==1 and r.bullets[0].v==Vector3.FORWARD*gun.speed)
	assert(b[FX.SMOKE].count==2 and b[FX.SMOKE].slots[0].start==p.model.flare.global_position)
	r.projectiles(.07)
	assert(r.bullets.is_empty() and r.barricades.pieces[wall].hp==95-gun.damage)
	assert(b[FX.CHIP].count==5 and b[FX.SCAR].count==1)
	assert(b[FX.SCAR].slots[0].basis.y.is_equal_approx(Vector3.BACK))
	r.barricades.hit(r,wall,100.)
	fx.tick(.02)
	assert(b[FX.SCAR].count==0 and b[FX.CHIP].count>5)
	fx.tick(5.)
	for id in ["Sling","Bow","Thorn"]: fx.muzzle(at,Vector3.RIGHT,id)
	assert(b[FX.SMOKE].count==0)
	fx.tick(5.)
	var body=StaticBody3D.new()
	r.add_child(body)
	seed(36)
	var expected=randf()
	seed(36)
	for key in FX.SURFACES:
		body.set_meta("surface",key)
		fx.impact(at,Vector3.DOWN,body)
		assert((b[FX.SCAR].count==1)==(key in ["stone","metal","wood"]))
		assert((b[FX.SPARK].count>0)==(key=="metal"))
		assert((b[FX.CHIP].count>0)==(key!="metal"))
		fx.tick(4.)
	for i in 100:
		fx.muzzle(at,Vector3.RIGHT,"Tactical")
		fx.impact(at,Vector3.UP,body)
		fx.explode(at,4.8,i%2==0)
	assert(randf()==expected)
	fx.tick(.092)
	for k in b.size():
		assert(b[k].count==FX.LIMITS[k] and b[k].mesh.visible_instance_count==b[k].count)
		for i in b[k].count:
			assert(b[k].slots[i].basis.is_finite())
	assert(fx.get_child_count()==FX.LIMITS.size())
	fx.tick(5.)
	for batch in b: assert(batch.mesh.visible_instance_count==0)
	var health=p.hp
	r.gear.detonate(r,at)
	assert(p.hp==health and b[FX.RING].count==1 and b[FX.FLAME].count>1)
	assert(b[FX.RING].slots[0].size.is_equal_approx(Vector3.ONE*5.2))
	fx.tick(1.2)
	for batch in b: assert(batch.count==0)
	print("PASS barrel, trajectory, damage, cover, materials, random stream, budgets and grenade")
	game.queue_free()
	await process_frame
	quit()
