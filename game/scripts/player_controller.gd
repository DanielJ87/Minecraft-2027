extends CharacterBody3D
class_name VoxelPlayer

@export var walk_speed := 5.0
@export var jump_velocity := 5.5
@export var mouse_sensitivity := 0.0025
@export var reach := 6.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var world_node: Node3D
var touch_look_id := -1
var last_touch_position := Vector2.ZERO
var touch_start_position := Vector2.ZERO

func _ready() -> void:
	world_node = get_parent().get_node_or_null("World")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if not OS.has_feature("mobile") else Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_view(event.relative)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			break_or_place_block(false)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			break_or_place_block(true)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F5:
		if world_node != null:
			world_node.call("save_world")
	elif event is InputEventScreenTouch:
		if event.pressed and touch_look_id == -1:
			touch_look_id = event.index
			last_touch_position = event.position
			touch_start_position = event.position
		elif not event.pressed and event.index == touch_look_id:
			if event.position.distance_to(touch_start_position) < 18.0:
				break_or_place_block(false)
			touch_look_id = -1
	elif event is InputEventScreenDrag and event.index == touch_look_id:
		var delta := event.position - last_touch_position
		last_touch_position = event.position
		_rotate_view(delta)

func _rotate_view(delta: Vector2) -> void:
	rotate_y(-delta.x * mouse_sensitivity)
	head.rotate_x(-delta.y * mouse_sensitivity)
	head.rotation.x = clampf(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * walk_speed
		velocity.z = direction.z * walk_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, walk_speed * 7.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, walk_speed * 7.0 * delta)
	move_and_slide()

func break_or_place_block(place: bool) -> void:
	var from := camera.global_position
	var to := from + -camera.global_transform.basis.z * reach
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or world_node == null:
		return
	var point: Vector3 = hit.position
	var normal: Vector3 = hit.normal
	if place:
		point += normal * 0.51
	else:
		point -= normal * 0.05
	var cell := Vector3i(roundi(point.x), roundi(point.y), roundi(point.z))
	if place:
		if global_position.distance_to(Vector3(cell) + Vector3.ONE * 0.5) <= reach:
			world_node.call("set_block", cell, 1)
	else:
		world_node.call("set_block", cell, 0)
