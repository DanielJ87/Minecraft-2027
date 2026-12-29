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
var mobile_move := Vector2.ZERO
var mobile_jump := false
var selected_block_kind := 1
var selected_label: Label

const BLOCK_NAMES := ["", "Césped", "Tierra", "Piedra", "Madera", "Hojas", "Arena", "Nieve"]

func _ready() -> void:
	world_node = get_parent().get_node_or_null("World")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if OS.has_feature("mobile"):
		_create_mobile_hud()

func _create_mobile_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "MobileHUD"
	add_child(layer)

	selected_label = Label.new()
	selected_label.text = "Bloque: " + BLOCK_NAMES[selected_block_kind]
	selected_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selected_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	selected_label.position = Vector2(0, 18)
	selected_label.size = Vector2(420, 34)
	selected_label.add_theme_color_override("font_color", Color.WHITE)
	selected_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	selected_label.add_theme_constant_override("shadow_offset_x", 2)
	selected_label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(selected_label)

	var movement := Control.new()
	movement.name = "MovementPad"
	movement.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	movement.position = Vector2(24, -190)
	movement.size = Vector2(190, 160)
	layer.add_child(movement)
	_add_hold_button(movement, "▲", Vector2(64, 0), Vector2(58, 52), "forward")
	_add_hold_button(movement, "▼", Vector2(64, 106), Vector2(58, 52), "back")
	_add_hold_button(movement, "◀", Vector2(0, 53), Vector2(58, 52), "left")
	_add_hold_button(movement, "▶", Vector2(128, 53), Vector2(58, 52), "right")

	var actions := Control.new()
	actions.name = "ActionButtons"
	actions.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	actions.position = Vector2(-206, -172)
	actions.size = Vector2(190, 145)
	layer.add_child(actions)
	_add_action_button(actions, "TIPO", Vector2(0, 0), Vector2(54, 48), "cycle")
	_add_action_button(actions, "GUARDAR", Vector2(57, 0), Vector2(54, 48), "save")
	_add_action_button(actions, "SALTAR", Vector2(114, 0), Vector2(76, 54), "jump")
	_add_action_button(actions, "ROMPER", Vector2(0, 72), Vector2(88, 54), "break")
	_add_action_button(actions, "PONER", Vector2(98, 72), Vector2(88, 54), "place")

func _add_hold_button(parent: Control, label_text: String, pos: Vector2, button_size: Vector2, direction: String) -> void:
	var button := Button.new()
	button.text = label_text
	button.position = pos
	button.size = button_size
	button.focus_mode = Control.FOCUS_NONE
	button.modulate = Color(1, 1, 1, 0.82)
	parent.add_child(button)
	button.button_down.connect(func(): _set_mobile_direction(direction, true))
	button.button_up.connect(func(): _set_mobile_direction(direction, false))

func _add_action_button(parent: Control, label_text: String, pos: Vector2, button_size: Vector2, action: String) -> void:
	var button := Button.new()
	button.text = label_text
	button.position = pos
	button.size = button_size
	button.focus_mode = Control.FOCUS_NONE
	button.modulate = Color(1, 1, 1, 0.88)
	parent.add_child(button)
	button.pressed.connect(func(): _run_mobile_action(action))

func _set_mobile_direction(direction: String, pressed: bool) -> void:
	match direction:
		"forward": mobile_move.y = -1.0 if pressed else 0.0
		"back": mobile_move.y = 1.0 if pressed else 0.0
		"left": mobile_move.x = -1.0 if pressed else 0.0
		"right": mobile_move.x = 1.0 if pressed else 0.0

func _run_mobile_action(action: String) -> void:
	match action:
		"jump": mobile_jump = true
		"break": break_or_place_block(false)
		"place": break_or_place_block(true)
		"cycle": _select_next_block()
		"save":
			if world_node != null and world_node.call("save_world"):
				print("Mundo guardado")

func _select_next_block() -> void:
	selected_block_kind += 1
	if selected_block_kind >= BLOCK_NAMES.size():
		selected_block_kind = 1
	if selected_label != null:
		selected_label.text = "Bloque: " + BLOCK_NAMES[selected_block_kind]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			break_or_place_block(false)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			break_or_place_block(true)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_view(event.relative)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F5:
		if world_node != null:
			world_node.call("save_world")
	elif event is InputEventKey and event.pressed and event.keycode >= KEY_1 and event.keycode <= KEY_7:
		selected_block_kind = event.keycode - KEY_0
		if selected_label != null:
			selected_label.text = "Bloque: " + BLOCK_NAMES[selected_block_kind]
	elif event is InputEventScreenTouch:
		if event.pressed and touch_look_id == -1 and event.position.x > get_viewport().get_visible_rect().size.x * 0.42:
			touch_look_id = event.index
			last_touch_position = event.position
		elif not event.pressed and event.index == touch_look_id:
			touch_look_id = -1
	elif event is InputEventScreenDrag and event.index == touch_look_id:
		var drag_event := event as InputEventScreenDrag
		var drag_delta: Vector2 = drag_event.position - last_touch_position
		last_touch_position = drag_event.position
		_rotate_view(drag_delta)

func _rotate_view(delta: Vector2) -> void:
	rotate_y(-delta.x * mouse_sensitivity)
	head.rotate_x(-delta.y * mouse_sensitivity)
	head.rotation.x = clampf(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump") or mobile_jump:
		velocity.y = jump_velocity
	mobile_jump = false

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if mobile_move.length() > 0.0:
		input_dir = mobile_move.normalized()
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
		if global_position.distance_to(Vector3(cell)) <= reach and global_position.distance_to(Vector3(cell)) > 1.35:
			world_node.call("set_block", cell, selected_block_kind)
	else:
		world_node.call("set_block", cell, 0)
