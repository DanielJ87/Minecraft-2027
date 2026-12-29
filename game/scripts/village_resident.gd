extends CharacterBody3D
class_name VillageResident

@export var home_position := Vector3.ZERO
@export var move_speed := 0.8

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var rng := RandomNumberGenerator.new()
var direction := Vector3.ZERO
var wander_timer := 0.0
var walk_phase := 0.0
var legs: Array[Node3D] = []

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	rng.randomize()
	_build_model()
	_choose_destination()

func _build_model() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.27
	capsule.height = 1.45
	shape.shape = capsule
	shape.position.y = 0.73
	add_child(shape)

	var robe := MeshInstance3D.new()
	var robe_mesh := BoxMesh.new()
	robe_mesh.size = Vector3(0.58, 0.82, 0.38)
	robe.mesh = robe_mesh
	robe.position = Vector3(0, 0.78, 0)
	robe.material_override = _material(Color(0.43, 0.34, 0.23))
	add_child(robe)

	var head := MeshInstance3D.new()
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.42, 0.42, 0.42)
	head.mesh = head_mesh
	head.position = Vector3(0, 1.42, -0.015)
	head.material_override = _material(Color(0.72, 0.52, 0.36))
	add_child(head)

	var nose := MeshInstance3D.new()
	var nose_mesh := BoxMesh.new()
	nose_mesh.size = Vector3(0.11, 0.16, 0.16)
	nose.mesh = nose_mesh
	nose.position = Vector3(0, 1.38, -0.27)
	nose.material_override = _material(Color(0.58, 0.37, 0.27))
	add_child(nose)

	var label := Label3D.new()
	label.text = "Habitante"
	label.position.y = 1.95
	label.font_size = 24
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)

	for side in [-1.0, 1.0]:
		var leg_pivot := Node3D.new()
		leg_pivot.position = Vector3(side * 0.15, 0.35, 0)
		add_child(leg_pivot)
		var leg := MeshInstance3D.new()
		var leg_mesh := BoxMesh.new()
		leg_mesh.size = Vector3(0.15, 0.48, 0.17)
		leg.mesh = leg_mesh
		leg.position.y = -0.2
		leg.material_override = _material(Color(0.25, 0.23, 0.22))
		leg_pivot.add_child(leg)
		legs.append(leg_pivot)

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	return material

func _choose_destination() -> void:
	var angle := rng.randf_range(0.0, TAU)
	var distance := rng.randf_range(1.0, 5.0)
	var destination := home_position + Vector3(cos(angle) * distance, 0, sin(angle) * distance)
	direction = destination - global_position
	direction.y = 0
	direction = direction.normalized()
	wander_timer = rng.randf_range(2.0, 5.0)

func _physics_process(delta: float) -> void:
	wander_timer -= delta
	if wander_timer <= 0.0 or global_position.distance_to(home_position) > 7.0:
		_choose_destination()
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.08
	if direction.length_squared() > 0.01:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 3.0)
		walk_phase += delta * 5.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, delta * 3.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 3.0)
	for i in range(legs.size()):
		legs[i].rotation.x = sin(walk_phase + (PI if i == 1 else 0.0)) * 0.22
	move_and_slide()
