extends CanvasLayer
## Controles táctiles independientes del HUD del jugador.
## Se instancia directamente en gameplay.tscn para que su creación no dependa
## del método _create_mobile_hud() del controlador del personaje.

var player: Node
var joystick_base: Panel
var joystick_knob: Panel

func _ready() -> void:
	layer = 20
	follow_viewport_enabled = false
	player = get_parent().get_node_or_null("Player")
	if player == null:
		push_error("MobileControls: no se encontró el nodo Player.")
		return
	_build_controls()
	print("MINECRAFT-2027: controles táctiles independientes creados.")

func _build_controls() -> void:
	var root := Control.new()
	root.name = "TouchControls"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	joystick_base = Panel.new()
	joystick_base.name = "VirtualJoystick"
	joystick_base.anchor_left = 0.0
	joystick_base.anchor_top = 1.0
	joystick_base.anchor_right = 0.0
	joystick_base.anchor_bottom = 1.0
	joystick_base.offset_left = 24.0
	joystick_base.offset_top = -176.0
	joystick_base.offset_right = 160.0
	joystick_base.offset_bottom = -40.0
	joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base_style := StyleBoxFlat.new()
	base_style.bg_color = Color(0.10, 0.15, 0.20, 0.78)
	base_style.border_color = Color(0.92, 0.96, 1.0, 0.95)
	base_style.set_border_width_all(3)
	base_style.set_corner_radius_all(68)
	joystick_base.add_theme_stylebox_override("panel", base_style)
	root.add_child(joystick_base)

	joystick_knob = Panel.new()
	joystick_knob.name = "JoystickKnob"
	joystick_knob.size = Vector2(58.0, 58.0)
	joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var knob_style := StyleBoxFlat.new()
	knob_style.bg_color = Color(0.82, 0.90, 1.0, 0.96)
	knob_style.set_corner_radius_all(30)
	joystick_knob.add_theme_stylebox_override("panel", knob_style)
	joystick_base.add_child(joystick_knob)
	player.set("joystick_base", joystick_base)
	player.set("joystick_knob", joystick_knob)
	player.set("joystick_radius", 39.0)

	var actions := Control.new()
	actions.name = "ActionButtons"
	actions.anchor_left = 1.0
	actions.anchor_top = 1.0
	actions.anchor_right = 1.0
	actions.anchor_bottom = 1.0
	actions.offset_left = -222.0
	actions.offset_top = -320.0
	actions.offset_right = -14.0
	actions.offset_bottom = -14.0
	root.add_child(actions)

	_add_hold(actions, "CORRER", Vector2(0, 0), Vector2(100, 48), "run")
	_add_hold(actions, "AGACHARSE", Vector2(106, 0), Vector2(102, 48), "crouch")
	_add_action(actions, "SALTAR", Vector2(0, 54), Vector2(100, 48), "jump")
	_add_action(actions, "ATACAR", Vector2(106, 54), Vector2(102, 48), "attack")
	_add_hold(actions, "MINAR", Vector2(0, 108), Vector2(100, 48), "mine")
	_add_action(actions, "PONER BLOQUES", Vector2(106, 108), Vector2(102, 48), "place")
	_add_hold(actions, "DEFENDER", Vector2(0, 162), Vector2(100, 48), "defend")
	_add_action(actions, "COMER", Vector2(106, 162), Vector2(102, 48), "eat")
	_add_action(actions, "TIPO", Vector2(0, 216), Vector2(62, 42), "cycle")
	_add_action(actions, "GUARDAR", Vector2(68, 216), Vector2(76, 42), "save")
	_add_action(actions, "ARMAD.", Vector2(150, 216), Vector2(58, 42), "armor")

	var hint := Label.new()
	hint.text = "MOVER"
	hint.anchor_left = 0.0
	hint.anchor_top = 1.0
	hint.anchor_right = 0.0
	hint.anchor_bottom = 1.0
	hint.offset_left = 24.0
	hint.offset_top = -208.0
	hint.offset_right = 160.0
	hint.offset_bottom = -180.0
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color.WHITE)
	hint.add_theme_color_override("font_shadow_color", Color.BLACK)
	root.add_child(hint)

	var inventory_button := Button.new()
	inventory_button.text = "MOCHILA"
	inventory_button.anchor_left = 1.0
	inventory_button.anchor_top = 0.0
	inventory_button.anchor_right = 1.0
	inventory_button.anchor_bottom = 0.0
	inventory_button.offset_left = -112.0
	inventory_button.offset_top = 18.0
	inventory_button.offset_right = -16.0
	inventory_button.offset_bottom = 62.0
	inventory_button.add_to_group("mobile_control_buttons")
	inventory_button.add_to_group("mobile_action_buttons")
	inventory_button.pressed.connect(func(): player.call("_toggle_inventory"))
	root.add_child(inventory_button)

	var settings_button := Button.new()
	settings_button.text = "⚙"
	settings_button.anchor_left = 1.0
	settings_button.anchor_top = 0.0
	settings_button.anchor_right = 1.0
	settings_button.anchor_bottom = 0.0
	settings_button.offset_left = -62.0
	settings_button.offset_top = 68.0
	settings_button.offset_right = -16.0
	settings_button.offset_bottom = 112.0
	settings_button.add_to_group("mobile_control_buttons")
	settings_button.add_to_group("mobile_action_buttons")
	settings_button.pressed.connect(func(): player.call("_open_controls_settings"))
	root.add_child(settings_button)

func _add_hold(parent: Control, caption: String, pos: Vector2, button_size: Vector2, action: String) -> void:
	var button := _new_button(parent, caption, pos, button_size)
	button.button_down.connect(func(): player.call("_set_mobile_hold", action, true))
	button.button_up.connect(func(): player.call("_set_mobile_hold", action, false))

func _add_action(parent: Control, caption: String, pos: Vector2, button_size: Vector2, action: String) -> void:
	var button := _new_button(parent, caption, pos, button_size)
	button.pressed.connect(func(): player.call("_run_mobile_action", action))

func _new_button(parent: Control, caption: String, pos: Vector2, button_size: Vector2) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = pos
	button.size = button_size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 13)
	button.modulate = Color(1.0, 1.0, 1.0, 0.94)
	button.add_to_group("mobile_control_buttons")
	button.add_to_group("mobile_action_buttons")
	parent.add_child(button)
	return button
