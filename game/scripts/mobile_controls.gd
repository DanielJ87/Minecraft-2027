extends CanvasLayer
## Controles táctiles: joystick analógico y botones con gestión multitáctil directa.

var player: Node
var joystick_base: Panel
var joystick_knob: Panel
var joystick_touch_id := -1
var joystick_radius := 58.0
var joystick_deadzone := 0.12
var touch_look_id := -1
var last_touch_position := Vector2.ZERO
var action_buttons: Dictionary = {}
var active_button_touches: Dictionary = {}
var hold_action_touch_counts: Dictionary = {}

func _ready() -> void:
	# Crear el HUD de forma síncrona al entrar en la escena. No depender de una
	# llamada diferida que puede no ejecutarse antes de que el usuario empiece.
	set_process(true)
	set_process_input(true)
	layer = 100
	follow_viewport_enabled = false
	visible = true
	_initialize_mobile_controls()


func _initialize_mobile_controls() -> void:
	if is_instance_valid(joystick_base):
		return
	# Construir primero la interfaz. Aunque el jugador tarde en estar disponible,
	# el HUD debe aparecer siempre al entrar al mundo y la referencia se reintenta.
	_build_controls()
	visible = true
	var root := get_node_or_null("TouchControls") as Control
	if root != null:
		root.visible = true
		root.show()
		root.queue_redraw()
	_bind_player()
	print("MINECRAFT-2027: HUD táctil creado; jugador conectado: ", is_instance_valid(player))


func _bind_player() -> void:
	var scene_root := get_parent()
	if scene_root == null:
		return
	var candidate := scene_root.get_node_or_null("Player")
	if candidate != null:
		player = candidate


func _process(_delta: float) -> void:
	# Respaldo: si Android demora o interrumpe la creación inicial, reconstruir
	# el HUD en el siguiente frame. La función evita duplicados.
	if not is_instance_valid(joystick_base):
		_initialize_mobile_controls()
	if not is_instance_valid(player):
		_bind_player()

func _notification(what: int) -> void:
	# Android puede pausar o desenfocar la app (notificación, cambio de ventana,
	# bloqueo o paso a segundo plano) sin entregar los eventos de soltar dedo.
	# Liberamos todas las entradas para evitar acciones táctiles trabadas al volver.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all_touch_inputs()

func _release_all_touch_inputs() -> void:
	if is_instance_valid(player):
		for action in hold_action_touch_counts.keys():
			_hold_action(str(action), false)
		player.set("mobile_move", Vector2.ZERO)
		# Evita que un salto táctil pendiente se ejecute al recuperar el foco.
		player.set("mobile_jump", false)
	joystick_touch_id = -1
	touch_look_id = -1
	active_button_touches.clear()
	hold_action_touch_counts.clear()
	for control in action_buttons.keys():
		if is_instance_valid(control):
			control.button_pressed = false
	_reset_knob()

func _build_controls() -> void:
	var root := Control.new()
	root.name = "TouchControls"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.visible = true
	root.z_index = 100
	add_child(root)

	var viewport_size := get_viewport().get_visible_rect().size
	var compact := viewport_size.x < 520.0 or viewport_size.y < 420.0
	var control_scale := clampf(minf(viewport_size.x / 420.0, viewport_size.y / 760.0), 0.72, 1.0)
	var joystick_size := 142.0 * control_scale if compact else 160.0 * control_scale
	joystick_radius = joystick_size * 0.36
	joystick_base = Panel.new()
	joystick_base.name = "VirtualJoystick"
	joystick_base.anchor_left = 0.0
	joystick_base.anchor_top = 1.0
	joystick_base.anchor_right = 0.0
	joystick_base.anchor_bottom = 1.0
	joystick_base.offset_left = 18.0 * control_scale
	joystick_base.offset_top = -joystick_size - 28.0 * control_scale
	joystick_base.offset_right = 18.0 * control_scale + joystick_size
	joystick_base.offset_bottom = -28.0 * control_scale
	joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base_style := StyleBoxFlat.new()
	base_style.bg_color = Color(0.10, 0.12, 0.14, 0.62)
	base_style.border_color = Color(0.85, 0.90, 0.95, 0.95)
	base_style.set_border_width_all(4)
	base_style.set_corner_radius_all(80)
	joystick_base.add_theme_stylebox_override("panel", base_style)
	root.add_child(joystick_base)

	joystick_knob = Panel.new()
	joystick_knob.name = "JoystickKnob"
	joystick_knob.size = Vector2(70.0, 70.0)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var knob_style := StyleBoxFlat.new()
	knob_style.bg_color = Color(0.78, 0.82, 0.86, 0.82)
	knob_style.border_color = Color(0.04, 0.05, 0.06, 0.70)
	knob_style.set_border_width_all(3)
	knob_style.set_corner_radius_all(36)
	joystick_knob.add_theme_stylebox_override("panel", knob_style)
	joystick_base.add_child(joystick_knob)
	call_deferred("_reset_knob")

	var button_size := 62.0 * control_scale
	var button_gap := 10.0 * control_scale
	var right_margin := 14.0 * control_scale
	var col_one := -(button_size * 2.0 + button_gap + right_margin)
	var col_two := -(button_size + right_margin)
	var row_one := -button_size * 3.0 - button_gap * 2.0 - 24.0 * control_scale
	var row_two := -button_size * 2.0 - button_gap - 24.0 * control_scale
	var row_three := -button_size - 24.0 * control_scale
	_add_button(root, "»", Vector2(col_one, row_one), Vector2(button_size, button_size), "run", true, Vector2(1, 1))
	_add_button(root, "↑", Vector2(col_two, row_one), Vector2(button_size, button_size), "jump", false, Vector2(1, 1))
	_add_button(root, "⚔", Vector2(col_one, row_two), Vector2(button_size, button_size), "attack", false, Vector2(1, 1))
	_add_button(root, "✚", Vector2(col_two, row_two), Vector2(button_size, button_size), "place", false, Vector2(1, 1))
	_add_button(root, "↓", Vector2(col_one, row_three), Vector2(button_size, button_size), "crouch", true, Vector2(1, 1))
	_add_button(root, "⛏", Vector2(col_two, row_three), Vector2(button_size, button_size), "mine", true, Vector2(1, 1))

	var hotbar := HBoxContainer.new()
	hotbar.name = "Hotbar"
	hotbar.add_to_group("mobile_control_buttons")
	hotbar.mouse_filter = Control.MOUSE_FILTER_STOP
	hotbar.anchor_left = 0.5
	hotbar.anchor_right = 0.5
	hotbar.anchor_top = 0.0
	hotbar.anchor_bottom = 0.0
	hotbar.position = Vector2(-140.0 * control_scale, 58.0 * control_scale)
	hotbar.size = Vector2(280.0 * control_scale, 40.0 * control_scale)
	hotbar.alignment = BoxContainer.ALIGNMENT_CENTER
	hotbar.add_theme_constant_override("separation", 2)
	root.add_child(hotbar)
	for i in range(8):
		var slot := Button.new()
		slot.text = ["■", "▧", "◈", "▦", "□", "▤", "◆", "⋯"][i]
		slot.custom_minimum_size = Vector2(33, 36) * control_scale
		slot.focus_mode = Control.FOCUS_NONE
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		slot.add_theme_font_size_override("font_size", int(18 * control_scale))
		_style_button(slot, i == 0)
		slot.pressed.connect(func(): _select_hotbar_slot(i))
		hotbar.add_child(slot)

	_add_button(root, "☰", Vector2(-58, 0), Vector2(48, 48), "inventory", false, Vector2(1, 0))
	_add_button(root, "⚙", Vector2(-112, 0), Vector2(48, 48), "settings", false, Vector2(1, 0))

func _add_button(root: Control, glyph: String, offset: Vector2, button_size: Vector2, action: String, hold: bool, anchor: Vector2) -> void:
	var button := Button.new()
	button.name = "Control_" + action
	button.anchor_left = anchor.x
	button.anchor_right = anchor.x
	button.anchor_top = anchor.y
	button.anchor_bottom = anchor.y
	button.position = offset
	button.size = button_size
	button.text = glyph
	button.focus_mode = Control.FOCUS_NONE
	# Los toques se procesan en _input para admitir varios dedos simultáneamente.
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_theme_font_size_override("font_size", 30)
	button.add_theme_color_override("font_color", Color(0.10, 0.11, 0.12, 0.95))
	button.add_theme_color_override("font_pressed_color", Color(0.02, 0.03, 0.04, 1.0))
	_style_button(button, false)
	button.add_to_group("mobile_control_buttons")
	root.add_child(button)
	action_buttons[button] = {"action": action, "hold": hold}

func _style_button(button: Button, selected: bool) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.78, 0.82, 0.86, 0.78)
	normal.border_color = Color(0.04, 0.05, 0.06, 0.98)
	normal.set_border_width_all(3 if selected else 4)
	normal.set_corner_radius_all(7)
	button.add_theme_stylebox_override("normal", normal)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.88, 0.90, 0.92, 0.55)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover", normal)

func _input(event: InputEvent) -> void:
	if not is_instance_valid(player) or joystick_base == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if joystick_touch_id == -1 and _screen_point_in_control(joystick_base, event.position, 36.0):
				joystick_touch_id = event.index
				_update_joystick(event.position)
				get_viewport().set_input_as_handled()
				return
			for control in action_buttons.keys():
				if is_instance_valid(control) and _screen_point_in_control(control, event.position):
					var data: Dictionary = action_buttons[control]
					var action := str(data["action"])
					active_button_touches[event.index] = {"action": action, "hold": bool(data["hold"]), "control": control}
					control.button_pressed = true
					# Las acciones de toque corto (saltar, atacar, colocar, inventario y ajustes)
					# se ejecutan al presionar; las acciones de mantener se liberan al soltar.
					if bool(data["hold"]):
						var touch_count := int(hold_action_touch_counts.get(action, 0))
						hold_action_touch_counts[action] = touch_count + 1
						# Un segundo dedo sobre la misma acción mantiene la pulsación;
						# no debe ejecutar por error una acción de toque corto.
						if touch_count == 0:
							_hold_action(action, true)
					else:
						_tap_action(action)
					get_viewport().set_input_as_handled()
					return
			if event.position.x > get_viewport().get_visible_rect().size.x * 0.42 and not _is_touch_over_ui(event.position):
				touch_look_id = event.index
				last_touch_position = event.position
				get_viewport().set_input_as_handled()
				return
		else:
			if event.index == joystick_touch_id:
				joystick_touch_id = -1
				player.set("mobile_move", Vector2.ZERO)
				_reset_knob()
				get_viewport().set_input_as_handled()
			if event.index == touch_look_id:
				touch_look_id = -1
				get_viewport().set_input_as_handled()
			if active_button_touches.has(event.index):
				var data: Dictionary = active_button_touches[event.index]
				if bool(data["hold"]):
					var action := str(data["action"])
					var touch_count := maxi(0, int(hold_action_touch_counts.get(action, 1)) - 1)
					if touch_count == 0:
						hold_action_touch_counts.erase(action)
						_hold_action(action, false)
					else:
						hold_action_touch_counts[action] = touch_count
				var control: Control = data["control"]
				if is_instance_valid(control):
						control.button_pressed = bool(data["hold"]) and touch_count > 0
				active_button_touches.erase(event.index)
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index == joystick_touch_id:
			_update_joystick(event.position)
			get_viewport().set_input_as_handled()
		elif event.index == touch_look_id:
			var drag_delta: Vector2 = event.position - last_touch_position
			last_touch_position = event.position
			player.call("_rotate_view", drag_delta)
			get_viewport().set_input_as_handled()

func _is_touch_over_ui(screen_position: Vector2) -> bool:
	for control in get_tree().get_nodes_in_group("mobile_control_buttons"):
		if is_instance_valid(control) and control is Control and control.is_visible_in_tree() and _screen_point_in_control(control, screen_position):
			return true
	return false

func _screen_to_local(control: Control, screen_position: Vector2) -> Vector2:
	# Los eventos táctiles llegan en coordenadas del viewport; los controles
	# de un CanvasLayer pueden tener otra transformación de canvas.
	return control.get_global_transform_with_canvas().affine_inverse() * screen_position

func _screen_point_in_control(control: Control, screen_position: Vector2, margin: float = 0.0) -> bool:
	var local_position := _screen_to_local(control, screen_position)
	return Rect2(Vector2.ZERO, control.size).grow(margin).has_point(local_position)

func _update_joystick(screen_position: Vector2) -> void:
	var local_position := _screen_to_local(joystick_base, screen_position)
	var center := joystick_base.size * 0.5
	var offset := local_position - center
	var travel := minf(joystick_radius, minf(joystick_base.size.x, joystick_base.size.y) * 0.38)
	if travel <= 0.0:
		return
	if offset.length() > travel:
		offset = offset.normalized() * travel
	# En pantalla, Y negativo es hacia arriba; en Input.get_vector, Y negativo es avanzar.
	var movement := offset / travel
	if movement.length() < joystick_deadzone:
		movement = Vector2.ZERO
	player.set("mobile_move", movement.limit_length(1.0))
	joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5 + offset

func _reset_knob() -> void:
	if is_instance_valid(joystick_base) and is_instance_valid(joystick_knob):
		joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5

func _hold_action(action: String, pressed: bool) -> void:
	if is_instance_valid(player):
		player.call("_set_mobile_hold", action, pressed)

func _tap_action(action: String) -> void:
	if not is_instance_valid(player):
		return
	match action:
		"inventory": player.call("_toggle_inventory")
		"settings": player.call("_open_controls_settings")
		_: player.call("_run_mobile_action", action)

func _select_hotbar_slot(index: int) -> void:
	if not is_instance_valid(player):
		return
	# El octavo bloque construible es el ID 9; el ID 8 corresponde al agua.
	# La barra rápida debe seleccionar únicamente bloques que se pueden colocar.
	var hotbar_blocks: Array[int] = [1, 2, 3, 4, 5, 6, 7, 9]
	if index < 0 or index >= hotbar_blocks.size():
		return
	player.set("selected_block_kind", hotbar_blocks[index])
	player.call("_update_inventory_hud")
