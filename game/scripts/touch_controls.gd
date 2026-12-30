extends CanvasLayer

var player: Node
var joystick: Panel
var knob: Panel
var joystick_touch := -1
var move_vector := Vector2.ZERO

func _ready() -> void:
	layer = 20
	name = "TouchControls"
	player = get_parent().get_node_or_null("Player")
	if player == null:
		push_error("TouchControls: no se encontró el nodo Player.")
		return
	_build_controls()
	print("TOUCH_CONTROLS_READY: controles táctiles creados.")

func _build_controls() -> void:
	var root := Control.new()
	root.name = "TouchControlsRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	joystick = Panel.new()
	joystick.name = "VirtualJoystick"
	joystick.anchor_left = 0.0
	joystick.anchor_top = 1.0
	joystick.anchor_right = 0.0
	joystick.anchor_bottom = 1.0
	joystick.offset_left = 24.0
	joystick.offset_top = -168.0
	joystick.offset_right = 164.0
	joystick.offset_bottom = -28.0
	joystick.mouse_filter = Control.MOUSE_FILTER_STOP
	var base_style := StyleBoxFlat.new()
	base_style.bg_color = Color(0.08, 0.12, 0.16, 0.82)
	base_style.border_color = Color(0.88, 0.94, 1.0, 0.95)
	base_style.set_border_width_all(3)
	base_style.set_corner_radius_all(70)
	joystick.add_theme_stylebox_override("panel", base_style)
	root.add_child(joystick)

	knob = Panel.new()
	knob.name = "JoystickKnob"
	knob.size = Vector2(58, 58)
	knob.position = (joystick.size - knob.size) * 0.5
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var knob_style := StyleBoxFlat.new()
	knob_style.bg_color = Color(0.76, 0.86, 0.98, 0.96)
	knob_style.set_corner_radius_all(30)
	knob.add_theme_stylebox_override("panel", knob_style)
	joystick.add_child(knob)

	var actions := GridContainer.new()
	actions.name = "ActionButtons"
	actions.columns = 2
	actions.anchor_left = 1.0
	actions.anchor_top = 1.0
	actions.anchor_right = 1.0
	actions.anchor_bottom = 1.0
	actions.offset_left = -220.0
	actions.offset_top = -310.0
	actions.offset_right = -12.0
	actions.offset_bottom = -12.0
	actions.add_theme_constant_override("h_separation", 8)
	actions.add_theme_constant_override("v_separation", 7)
	actions.mouse_filter = Control.MOUSE_FILTER_PASS
	root.add_child(actions)

	_add_button(actions, "CORRER", "hold_run")
	_add_button(actions, "AGACHARSE", "hold_crouch")
	_add_button(actions, "SALTAR", "jump")
	_add_button(actions, "ATACAR", "attack")
	_add_button(actions, "MINAR", "hold_mine")
	_add_button(actions, "PONER", "place")
	_add_button(actions, "DEFENDER", "hold_defend")
	_add_button(actions, "COMER", "eat")
	_add_button(actions, "CAMBIAR", "cycle")
	_add_button(actions, "GUARDAR", "save")
	_add_button(actions, "MOCHILA", "inventory")
	_add_button(actions, "ARMADURA", "armor")

func _add_button(parent: GridContainer, caption: String, action: String) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(100, 46)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.add_theme_font_size_override("font_size", 13)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.08, 0.16, 0.12, 0.88)
	normal.border_color = Color(0.72, 0.91, 0.58, 0.96)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(9)
	button.add_theme_stylebox_override("normal", normal)
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0.28, 0.48, 0.18, 0.98)
	pressed.border_color = Color(0.9, 1.0, 0.72, 1.0)
	pressed.set_border_width_all(2)
	pressed.set_corner_radius_all(9)
	button.add_theme_stylebox_override("pressed", pressed)
	parent.add_child(button)
	if action.begins_with("hold_"):
		var hold_action := action.trim_prefix("hold_")
		button.button_down.connect(func(): _set_hold(hold_action, true))
		button.button_up.connect(func(): _set_hold(hold_action, false))
	else:
		button.pressed.connect(func(): _run_action(action))

func _input(event: InputEvent) -> void:
	if player == null or not is_instance_valid(player) or joystick == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed and joystick.get_global_rect().grow(18.0).has_point(event.position) and joystick_touch == -1:
			joystick_touch = event.index
			_update_joystick(event.position)
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == joystick_touch:
			joystick_touch = -1
			_reset_joystick()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == joystick_touch:
		_update_joystick(event.position)
		get_viewport().set_input_as_handled()

func _update_joystick(screen_position: Vector2) -> void:
	var center := joystick.global_position + joystick.size * 0.5
	var offset := screen_position - center
	var radius := 43.0
	if offset.length() > radius:
		offset = offset.normalized() * radius
	move_vector = Vector2(offset.x, offset.y) / radius
	knob.position = (joystick.size - knob.size) * 0.5 + offset
	player.set("mobile_move", move_vector)

func _reset_joystick() -> void:
	move_vector = Vector2.ZERO
	knob.position = (joystick.size - knob.size) * 0.5
	player.set("mobile_move", Vector2.ZERO)

func _set_hold(action: String, pressed: bool) -> void:
	if player == null or not is_instance_valid(player):
		return
	match action:
		"run": player.set("mobile_run", pressed)
		"crouch": player.set("mobile_crouch", pressed)
		"mine":
			player.set("mobile_mining", pressed)
			if pressed:
				player.set("mobile_mining_timer", 0.0)
		"defend": player.set("mobile_defend", pressed)

func _run_action(action: String) -> void:
	if player == null or not is_instance_valid(player):
		return
	match action:
		"jump": player.set("mobile_jump", true)
		"attack": player.call("attack_target")
		"place": player.call("break_or_place_block", true)
		"eat": player.call("eat_food")
		"cycle": player.call("_select_next_block")
		"save": player.call("_save_game")
		"inventory": player.call("_toggle_inventory")
		"armor": player.call("equip_armor")
