extends Control

@onready var background: TextureRect = $Background

var status_label: Label
var menu_scroll: ScrollContainer
var menu_content: VBoxContainer
var page_box: VBoxContainer
var play_button: Button
var update_button: Button
var google_button: Button
var _update_checked := false
var _update_required := false
var _android := false
var _auth_ready := false
var _settings := ConfigFile.new()

func _ready() -> void:
	_android = OS.get_name() == "Android"
	_settings.load("user://settings.cfg")
	_build_interface()
	UpdateManager.check_finished.connect(_on_update_check_finished)
	GoogleAuth.auth_ready.connect(_on_auth_ready)
	GoogleAuth.auth_state_changed.connect(_on_auth_state_changed)
	GoogleAuth.auth_failure.connect(_on_auth_failure)
	if UpdateManager.check_complete:
		_on_update_check_finished(UpdateManager.update_required, "Comprobación de versiones completada.")
	else:
		_set_status("Comprobando actualizaciones…")
	if _android:
		_auth_ready = GoogleAuth.is_ready()
	_update_account_button()

func _build_interface() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.05, 0.03, 0.28)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var panel := PanelContainer.new()
	panel.name = "FunctionalMenu"
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	var viewport_size := get_viewport_rect().size
	var half_width := minf(270.0, maxf(150.0, viewport_size.x * 0.46))
	var half_height := minf(330.0, maxf(150.0, viewport_size.y * 0.47))
	panel.offset_left = -half_width
	panel.offset_top = -half_height
	panel.offset_right = half_width
	panel.offset_bottom = half_height
	panel.custom_minimum_size = Vector2(320, 0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.055, 0.04, 0.96)
	panel_style.border_color = Color(0.55, 0.78, 0.36, 0.95)
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(16)
	panel_style.content_margin_left = 18
	panel_style.content_margin_right = 18
	panel_style.content_margin_top = 14
	panel_style.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", panel_style)
	add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	menu_scroll = scroll

	menu_content = VBoxContainer.new()
	menu_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_content.add_theme_constant_override("separation", 8)
	scroll.add_child(menu_content)

	var heading := Label.new()
	heading.text = "MINECRAFT 2027"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 30)
	heading.add_theme_color_override("font_color", Color(0.78, 0.95, 0.48))
	menu_content.add_child(heading)

	var subtitle := Label.new()
	subtitle.text = "Construí · Explorá · Sobreviví"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 15)
	menu_content.add_child(subtitle)

	play_button = _add_button(menu_content, "▶  JUGAR", _on_play_pressed, 54)
	_add_button(menu_content, "MULTIJUGADOR", _on_multiplayer_pressed)
	_add_button(menu_content, "OPCIONES", _on_options_pressed)
	_add_button(menu_content, "LOGROS", _on_achievements_pressed)
	_add_button(menu_content, "SALIR", _on_exit_pressed)

	var separator := HSeparator.new()
	menu_content.add_child(separator)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	menu_content.add_child(grid)
	google_button = _add_button(grid, "CUENTA", _on_account_pressed, 42)
	_add_button(grid, "TIENDA", _on_store_pressed, 42)
	_add_button(grid, "PREMIUM", _on_premium_pressed, 42)
	_add_button(grid, "COMUNIDAD", _on_community_pressed, 42)
	_add_button(grid, "AYUDA", _on_help_pressed, 42)
	update_button = _add_button(menu_content, "ACTUALIZAR JUEGO", _on_update_pressed, 42)
	update_button.visible = false

	status_label = Label.new()
	status_label.text = "Preparando el juego…"
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_font_size_override("font_size", 13)
	menu_content.add_child(status_label)

	page_box = VBoxContainer.new()
	page_box.visible = false
	page_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_box.add_theme_constant_override("separation", 12)
	scroll.add_child(page_box)

func _add_button(parent: Node, caption: String, callback: Callable, height: float = 46) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 17)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _set_status(message: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = message

func _open_page(title: String, description: String) -> void:
	menu_scroll.scroll_vertical = 0
	menu_content.visible = false
	page_box.visible = true
	for child in page_box.get_children():
		child.queue_free()
	var heading := Label.new()
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 25)
	heading.add_theme_color_override("font_color", Color(0.78, 0.95, 0.48))
	page_box.add_child(heading)
	var body := Label.new()
	body.text = description
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 16)
	page_box.add_child(body)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 12
	page_box.add_child(spacer)
	_add_button(page_box, "VOLVER AL MENÚ", _close_page, 50)

func _close_page() -> void:
	page_box.visible = false
	menu_content.visible = true
	menu_scroll.scroll_vertical = 0

func _on_update_check_finished(required: bool, message: String) -> void:
	_update_checked = true
	_update_required = required
	update_button.visible = required
	update_button.disabled = UpdateManager.package_url.is_empty()
	if required:
		play_button.disabled = true
		_set_status("ACTUALIZACIÓN OBLIGATORIA " + UpdateManager.latest_version + ". " + UpdateManager.release_notes)
	else:
		play_button.disabled = false
		if UpdateManager.verification_failed_without_cache:
			_set_status("No se pudo verificar la versión. Podés jugar en modo individual; las funciones online pueden no estar disponibles.")
		else:
			_set_status(message)

func _on_auth_ready(ready: bool, message: String) -> void:
	_auth_ready = ready
	_update_account_button()
	if not ready:
		_set_status("Cuenta opcional no configurada: " + message)

func _on_auth_state_changed(_signed_in: bool, _user_data: Dictionary) -> void:
	_update_account_button()

func _on_auth_failure(message: String) -> void:
	_set_status("No se pudo iniciar sesión: " + message)
	_update_account_button()

func _update_account_button() -> void:
	if not is_instance_valid(google_button):
		return
	if _android and GoogleAuth.is_signed_in():
		google_button.text = "CUENTA · CONECTADA"
	else:
		google_button.text = "CUENTA"

func _on_play_pressed() -> void:
	if _update_required:
		_set_status("Instalá la actualización obligatoria antes de jugar.")
		return
	var result := get_tree().change_scene_to_file("res://scenes/gameplay.tscn")
	if result != OK:
		_set_status("No se pudo abrir el mundo. Código de error: " + str(result))

func _on_multiplayer_pressed() -> void:
	_open_page("MULTIJUGADOR", "El acceso al modo online está en preparación. El chat de texto y voz también requiere terminar la configuración del servidor. El modo individual funciona sin iniciar sesión.")

func _on_options_pressed() -> void:
	_open_page("OPCIONES", "Ajustes locales guardados en este dispositivo. El volumen se puede modificar aquí.")
	var volume_label := Label.new()
	volume_label.text = "Volumen general"
	page_box.add_child(volume_label)
	var volume := HSlider.new()
	volume.min_value = 0
	volume.max_value = 1
	volume.step = 0.05
	volume.value = float(_settings.get_value("audio", "master_volume", 1.0))
	volume.value_changed.connect(_on_volume_changed)
	page_box.add_child(volume)
	var mute := CheckButton.new()
	mute.text = "Silenciar sonido"
	mute.button_pressed = bool(_settings.get_value("audio", "muted", false))
	mute.toggled.connect(_on_mute_changed)
	page_box.add_child(mute)

func _on_volume_changed(value: float) -> void:
	_settings.set_value("audio", "master_volume", value)
	_settings.save("user://settings.cfg")
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(value, 0.001)))

func _on_mute_changed(enabled: bool) -> void:
	_settings.set_value("audio", "muted", enabled)
	_settings.save("user://settings.cfg")
	AudioServer.set_bus_mute(0, enabled)

func _on_achievements_pressed() -> void:
	_open_page("LOGROS", "Los logros y sus recompensas todavía no están implementados. Esta pantalla ya está conectada y se actualizará cuando se integre el registro de progreso.")

func _on_account_pressed() -> void:
	if _android and GoogleAuth.is_ready():
		if GoogleAuth.is_signed_in():
			_open_page("CUENTA", "Tu cuenta de Google está conectada. Podés cerrar sesión desde aquí.")
			_add_button(page_box, "CERRAR SESIÓN", _on_sign_out_pressed, 48)
		else:
			_open_page("CUENTA", "La cuenta es opcional para jugar en modo individual. Iniciá sesión para habilitar las funciones de perfil cuando estén configuradas.")
			_add_button(page_box, "INICIAR SESIÓN CON GOOGLE", _on_sign_in_pressed, 48)
	else:
		_open_page("CUENTA", "El inicio de sesión todavía no está configurado en esta compilación. No bloquea el modo individual ni el guardado local.")

func _on_sign_in_pressed() -> void:
	GoogleAuth.sign_in_with_google()

func _on_sign_out_pressed() -> void:
	GoogleAuth.sign_out()
	_open_page("CUENTA", "Se solicitó cerrar la sesión de Google.")

func _on_store_pressed() -> void:
	_open_page("TIENDA", "La tienda todavía no procesa compras. No se realizará ningún cobro desde esta pantalla. El catálogo y las compras seguras se habilitarán cuando se integre el sistema oficial.")

func _on_premium_pressed() -> void:
	_open_page("PREMIUM", "La membresía Premium está en desarrollo. No hay pagos activos ni suscripciones habilitadas en esta versión.")

func _on_community_pressed() -> void:
	_open_page("COMUNIDAD", "La comunidad online todavía no tiene un servidor o enlace oficial configurado. Esta sección ya responde y se conectará cuando el servicio esté listo.")

func _on_help_pressed() -> void:
	_open_page("AYUDA", "Cómo empezar: tocá JUGAR para entrar al mundo. Usá el control de movimiento para caminar, arrastrá la pantalla para mirar y los controles de acción para interactuar. Los mundos se guardan en el dispositivo.")

func _on_update_pressed() -> void:
	if UpdateManager.package_url.is_empty():
		_set_status("La actualización está anunciada, pero todavía no hay un instalador publicado.")
	else:
		UpdateManager.open_update_page()

func _on_exit_pressed() -> void:
	get_tree().quit()
