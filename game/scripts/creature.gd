extends CharacterBody3D
class_name VoxelCreature

@export var body_color := Color(0.48, 0.62, 0.34)
@export var move_speed := 1.15
@export var wander_radius := 7.0
@export var hostile := false
@export var boss := false
@export_range(0, 3) var dimension_id := 0
@export var boss_name := "Guardián"

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var rng := RandomNumberGenerator.new()
var direction := Vector3.ZERO
var change_timer := 0.0
var leg_pivots: Array[Node3D] = []
var walk_phase := 0.0
var player_node: Node3D
var fleeing := false
var health := 8
var max_health := 8
var boss_label: Label3D
var is_dead := false

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	player_node = get_tree().current_scene.get_node_or_null("Player")
	if hostile:
		if dimension_id == 1:
			body_color = Color(0.65, 0.19, 0.08)
		elif dimension_id == 2:
			body_color = Color(0.18, 0.68, 0.82)
		elif dimension_id == 3:
			body_color = Color(0.34, 0.10, 0.52)
		else:
			body_color = Color(0.30, 0.16, 0.19)
		move_speed = 1.45
		health = 12
	if boss:
		health = 90
		max_health = 90
		move_speed *= 0.78
	else:
		max_health = health
	rng.randomize()
	_build_creature()
	_choose_direction()

func _build_creature() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.68 if boss else 0.31
	capsule.height = 1.9 if boss else 0.92
	collision.shape = capsule
	collision.position.y = 0.95 if boss else 0.48
	add_child(collision)

	var body := MeshInstance3D.new()
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.42
	body_mesh.height = 0.78
	body.mesh = body_mesh
	body.scale = Vector3(2.0, 1.65, 2.2) if boss else Vector3(1.0, 0.78, 1.35)
	body.position = Vector3(0, 0.92 if boss else 0.58, 0)
	body.material_override = _make_material(body_color)
	add_child(body)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.23
	head_mesh.height = 0.46
	head.mesh = head_mesh
	head.position = Vector3(0, 1.48 if boss else 0.83, -0.76 if boss else -0.43)
	head.material_override = _make_material(body_color.lightened(0.12))
	add_child(head)

	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.035
		eye_mesh.height = 0.07
		eye.mesh = eye_mesh
		eye.position = Vector3(side * 0.13, 0.88, -0.62)
		eye.material_override = _make_material(Color(0.06, 0.05, 0.04))
		add_child(eye)

	for x in [-0.23, 0.23]:
		for z in [-0.25, 0.25]:
			var pivot := Node3D.new()
			pivot.position = Vector3(x, 0.34, z)
			add_child(pivot)
			var leg := MeshInstance3D.new()
			var leg_mesh := CylinderMesh.new()
			leg_mesh.top_radius = 0.075
			leg_mesh.bottom_radius = 0.09
			leg_mesh.height = 0.38
			leg.mesh = leg_mesh
			leg.position.y = -0.16
			leg.material_override = _make_material(body_color.darkened(0.18))
			pivot.add_child(leg)
			if boss:
				pivot.scale = Vector3(1.7, 1.6, 1.7)
			leg_pivots.append(pivot)
	if boss:
		boss_label = Label3D.new()
		boss_label.text = boss_name + "  " + str(health) + "/" + str(max_health)
		boss_label.position = Vector3(0, 2.6, 0)
		boss_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		boss_label.font_size = 30
		boss_label.modulate = Color(1.0, 0.78, 0.45)
		add_child(boss_label)
		for side in [-1.0, 1.0]:
			var spike := MeshInstance3D.new()
			var spike_mesh := CylinderMesh.new()
			spike_mesh.top_radius = 0.0
			spike_mesh.bottom_radius = 0.16
			spike_mesh.height = 0.72
			spike.mesh = spike_mesh
			spike.position = Vector3(side * 0.48, 1.55, -0.25)
			spike.rotation.z = side * -0.35
			spike.material_override = _make_material(body_color.lightened(0.3))
			add_child(spike)

func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material

func _choose_direction() -> void:
	var angle := rng.randf_range(0.0, TAU)
	direction = Vector3(cos(angle), 0.0, sin(angle))
	change_timer = rng.randf_range(1.8, 4.5)
	if rng.randf() < 0.22:
		direction = Vector3.ZERO
		change_timer = rng.randf_range(1.0, 2.4)

func take_hit(damage: int) -> void:
	if is_dead:
		return
	health = maxi(0, health - maxi(1, damage))
	if boss_label != null:
		boss_label.text = boss_name + "  " + str(health) + "/" + str(max_health)
	if health <= 0:
		is_dead = true
		if is_instance_valid(player_node) and player_node.has_method("add_item"):
			if boss:
				player_node.call("add_item", 63 + dimension_id, 1)
			player_node.call("add_item", 13, 2 if hostile else 1)
			if not hostile and player_node.has_method("add_item"):
				player_node.call("add_item", 16, 2)
		queue_free()

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	fleeing = false
	var attacking := false
	if is_instance_valid(player_node):
		var offset := player_node.global_position - global_position
		offset.y = 0.0
		if hostile and offset.length() < (14.0 if boss else 9.0):
			direction = offset.normalized()
			attacking = true
			change_timer = 0.4
			if offset.length() < (2.1 if boss else 1.35) and player_node.has_method("take_damage"):
				player_node.call("take_damage", 6 if boss else 2)
		elif not hostile and offset.length() < 4.5 and offset.length() > 0.01:
			direction = -offset.normalized()
			fleeing = true
			change_timer = 0.5
	if not fleeing and not attacking:
		change_timer -= delta
		if change_timer <= 0.0:
			_choose_direction()

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.08

	if direction.length_squared() > 0.01:
		var current_speed := move_speed * (2.0 if fleeing else 1.0)
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 4.0)
		walk_phase += delta * 7.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * 4.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * 4.0 * delta)

	for i in range(leg_pivots.size()):
		var phase_offset := 0.0 if i % 2 == 0 else PI
		leg_pivots[i].rotation.x = sin(walk_phase + phase_offset) * (0.32 if direction.length_squared() > 0.01 else 0.0)

	move_and_slide()
