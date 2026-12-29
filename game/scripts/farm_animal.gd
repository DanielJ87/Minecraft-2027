extends CharacterBody3D
class_name FarmAnimal

@export_enum("Vaca", "Oveja", "Gallina") var species := 0
@export var home_position := Vector3.ZERO
@export var wander_radius := 6.0

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var rng := RandomNumberGenerator.new()
var direction := Vector3.ZERO
var change_timer := 0.0
var walk_phase := 0.0
var legs: Array[Node3D] = []
var health := 8
var is_dead := false
var player_node: Node3D

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	rng.randomize()
	player_node = get_tree().current_scene.get_node_or_null("Player")
	_build_model()
	_choose_direction()

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	return material

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.position = pos
	part.material_override = _mat(color)
	parent.add_child(part)
	return part

func _build_model() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34 if species != 2 else 0.22
	capsule.height = 0.95 if species != 2 else 0.62
	shape.shape = capsule
	shape.position.y = capsule.height * 0.5
	add_child(shape)
	var body_color := Color(0.58, 0.36, 0.22)
	var body_size := Vector3(0.82, 0.62, 1.15)
	if species == 1:
		body_color = Color(0.88, 0.86, 0.78)
	elif species == 2:
		body_color = Color(0.91, 0.78, 0.35)
		body_size = Vector3(0.48, 0.42, 0.62)
	_box(self, body_size, Vector3(0, 0.68, 0), body_color)
	_box(self, Vector3(0.42, 0.42, 0.42), Vector3(0, 0.93, -0.55), body_color.darkened(0.04))
	if species == 0:
		_box(self, Vector3(0.13, 0.18, 0.18), Vector3(-0.15, 1.19, -0.59), Color(0.92, 0.88, 0.72))
		_box(self, Vector3(0.13, 0.18, 0.18), Vector3(0.15, 1.19, -0.59), Color(0.92, 0.88, 0.72))
	elif species == 1:
		_box(self, Vector3(0.18, 0.14, 0.18), Vector3(-0.22, 1.08, -0.58), Color(0.45, 0.43, 0.39))
		_box(self, Vector3(0.18, 0.14, 0.18), Vector3(0.22, 1.08, -0.58), Color(0.45, 0.43, 0.39))
	else:
		_box(self, Vector3(0.12, 0.22, 0.12), Vector3(0, 1.18, -0.57), Color(0.88, 0.22, 0.12))
	for x in [-0.24, 0.24]:
		for z in [-0.34, 0.34]:
			var pivot := Node3D.new()
			pivot.position = Vector3(x, 0.42, z)
			add_child(pivot)
			_box(pivot, Vector3(0.14, 0.42, 0.15), Vector3(0, -0.19, 0), body_color.darkened(0.22))
			legs.append(pivot)
	var label := Label3D.new()
	label.text = ["Vaca", "Oveja", "Gallina"][species]
	label.font_size = 18
	label.position.y = 1.48
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)

func _choose_direction() -> void:
	var angle := rng.randf_range(0.0, TAU)
	direction = Vector3(cos(angle), 0, sin(angle))
	if rng.randf() < 0.25:
		direction = Vector3.ZERO
	change_timer = rng.randf_range(2.0, 4.5)

func take_hit(damage: int) -> void:
	if is_dead:
		return
	health -= maxi(1, damage)
	if health <= 0:
		is_dead = true
		if is_instance_valid(player_node) and player_node.has_method("add_item"):
			player_node.call("add_item", 13, 2 if species != 2 else 1)
			if species == 0:
				player_node.call("add_item", 16, 2)
			elif species == 1:
				player_node.call("add_item", 46, 2)
		queue_free()

func _physics_process(delta: float) -> void:
	change_timer -= delta
	if change_timer <= 0.0 or global_position.distance_to(home_position) > wander_radius:
		_choose_direction()
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.08
	velocity.x = direction.x * 0.75
	velocity.z = direction.z * 0.75
	if direction.length_squared() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 3.0)
		walk_phase += delta * 5.0
	for i in range(legs.size()):
		legs[i].rotation.x = sin(walk_phase + (PI if i % 2 == 0 else 0.0)) * 0.2
	move_and_slide()
