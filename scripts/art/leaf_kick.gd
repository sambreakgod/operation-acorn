extends CPUParticles3D

# One reusable, world-space burst. The squirrel moves away from the leaves.
func _ready():
	var leaf=Carve.new()
	var tip=Vector3(0,.04,-.17)
	var stem=Vector3(0,0,.13)
	var vein=Vector3(0,.04,0)
	for side in [-1,1]:
		var edge=Vector3(.095*side,0,.035)
		leaf.tri(stem,edge,vein,"ec7229")
		leaf.tri(vein,edge,tip,"ffb42f")
	mesh=leaf.bake()
	emitting=false
	one_shot=true
	local_coords=false
	amount=11
	explosiveness=.94
	lifetime=.56
	position=Vector3.UP*.12
	direction=Vector3.UP
	spread=73
	initial_velocity_min=1.6
	initial_velocity_max=3.6
	gravity=Vector3.DOWN*12
	angular_velocity_min=-440
	angular_velocity_max=440
	scale_amount_min=.45
	scale_amount_max=1.0
	var fade=Curve.new()
	fade.add_point(Vector2(0,1))
	fade.add_point(Vector2(.68,.9))
	fade.add_point(Vector2(1,0))
	scale_amount_curve=fade

func kick():
	restart()
	emitting=true
