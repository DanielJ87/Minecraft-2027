extends Control

# La imagen menu_bg.png ya contiene todo el arte y los rótulos del menú.
# Se usan zonas táctiles transparentes para evitar dibujar un segundo menú.
@onready var background: TextureRect = $Background

var page_layer: ColorRect
var page_panel: PanelContainer
var page_content: VBoxContainer
var status_label: Label
var _update_required := false
var _settings := ConfigFile.new()
var _hotspots: Array[Dictionary] = []

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_hotspots()

func _ready() -> void:
	_settings.load("user://settings.cfg")
	_build_hotspots()
	UpdateManager.check_finished.connect(_on_update_check_finished)
	if UpdateManager.check_complete:
		_on_update_check_finished(UpdateManager.update_required, "Versión comprobada.")
	else:
		_show_status("Comprobando actualizaciones…")

func _build_hotspots() -> void:
	# Coordenadas normalizadas sobre la imagen original de 1646 x 941.
	# Se convierten a píxeles usando el rectángulo real de la imagen (sin recortes).
	_add_hotspot("Jugar", Rect2(0.365, 0.347, 0.272, 0.094), _on_play_pressed)
	_add_hotspot("Multijugador", Rect2(0.365, 0.447, 0.272, 0.091), _on_multiplayer_pressed)
	_add_hotspot("Opciones", Rect2(0.365, 0.544, 0.272, 0.088), _on_options_pressed)
	_add_hotspot("Logros", Rect2(0.365, 0.636, 0.272, 0.087), _on_achievements_pressed)
	_add_hotspot("Salir", Rect2(0.365, 0.726, 0.272, 0.079), _on_exit_pressed)
	_add_hotspot("Cuenta", Rect2(0.252, 0.829, 0.084, 0.119), _on_account_pressed)
	_add_hotspot("Tienda", Rect2(0.350, 0.829, 0.086, 0.119), _on_store_pressed)
	_add_hotspot("Premium", Rect2(0.452, 0.829, 0.094, 0.119), _on_premium_pressed)
	_add_hotspot("Comunidad", Rect2(0.562, 0.829, 0.094, 0.119), _on_community_pressed)
	_add_hotspot("Ayuda", Rect2(0.669, 0.829, 0.082, 0.119), _on_help_pressed)

	page_layer = ColorRect.new()
	page_layer.name = "PageLayer"
	page_layer.color = Color(0, 0, 0, 0.72)
	page_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_layer.visible = false
	page_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(page_layer)

	page_panel = PanelContainer.new()
	page_panel.anchor_left = 0.5
	page_panel.anchor_top = 0.5
	page_panel.anchor_right = 0.5
	page_panel.anchor_bottom = 0.5
	page_panel.offset_left = -minf(260.0, get_viewport_rect().size.x * 0.43)
	page_panel.offset_top = -minf(260.0, get_viewport_rect().size.y * 0.42)
	page_panel.offset_right = minf(260.0, get_viewport_rect().size.x * 0.43)
	page_panel.offset_bottom = minf(260.0, get_viewport_rect().size.y * 0.42)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.09, 0.08, 0.98)
	style.border_color = Color(0.55, 0.78, 0.36)
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	page_panel.add_theme_stylebox_override("panel", style)
	page_layer.add_child(page_panel)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page_panel.add_child(scroll)
	page_content = VBoxContainer.new()
	page_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_content.add_theme_constant_override("separation", 12)
	scroll.add_child(page_content)

func _add_hotspot(label: String, area: Rect2, callback: Callable) -> void:
	var button := Button.new()
	button.name = label
	button.text = ""
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(1, 1, 1, 0.12)
	hover.set_corner_radius_all(8)
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0.6, 0.9, 0.3, 0.22)
	pressed.set_corner_radius_all(8)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.pressed.connect(callback)
	add_child(button)
	_hotspots.append({"button": button, "area": area})
	_layout_hotspots()

func _layout_hotspots() -> void:
	if not is_node_ready() or background.texture == null:
		return
	var viewport_size := get_viewport_rect().size
	var texture_size := background.texture.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return
	# Debe coincidir con KEEP_ASPECT_CENTERED: imagen completa, sin recortar.
	var scale_factor := minf(viewport_size.x / texture_size.x, viewport_size.y / texture_size.y)
	var drawn_size := texture_size * scale_factor
	var image_origin := (viewport_size - drawn_size) * 0.5
	for item in _hotspots:
		var area: Rect2 = item["area"]
		var button: Button = item["button"]
		button.position = image_origin + area.position * drawn_size
		button.size = area.size * drawn_size

func _show_status(message: String) -> void:
	# Estado no intrusivo: no tapa los botones dibujados en el fondo.
	print("MINECRAFT-2027: ", message)

func _open_page(title: String, description: String) -> void:
	for child in page_content.get_children():
		page_content.remove_child(child)
		child.queue_free()
	page_layer.visible = true
	var heading := Label.new()
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 25)
	heading.add_theme_color_override("font_color", Color(0.78, 0.95, 0.48))
	page_content.add_child(heading)
	var body := Label.new()
	body.text = description
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 16)
	page_content.add_child(body)
	_add_page_button("VOLVER AL MENÚ", _close_page)

func _add_page_button(caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 48
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	page_content.add_child(button)
	return button

func _close_page() -> void:
	page_layer.visible = false

func _on_update_check_finished(required: bool, message: String) -> void:
	_update_required = required
	if required:
		_open_page("ACTUALIZACIÓN OBLIGATORIA", "Se requiere la versión " + UpdateManager.latest_version + ".\n" + UpdateManager.release_notes)
		if not UpdateManager.package_url.is_empty():
			_add_page_button("ABRIR ACTUALIZACIÓN", _on_update_pressed)
	else:
		_show_status(message)

func _on_play_pressed() -> void:
	if _update_required:
		_open_page("ACTUALIZACIÓN REQUERIDA", "Instalá la actualización antes de entrar al mundo.")
		return
	var error := get_tree().change_scene_to_file("res://scenes/gameplay.tscn")
	if error != OK:
		_open_page("ERROR AL ABRIR EL MUNDO", "No se pudo cargar la partida. Código: " + str(error))

func _on_multiplayer_pressed() -> void:
	_open_page("MULTIJUGADOR", "El modo multijugador y sus servidores todavía necesitan integración y pruebas. El modo individual está disponible desde Jugar.")

func _on_options_pressed() -> void:
	_open_page("OPCIONES", "Configuración de audio guardada en este dispositivo.")
	var volume_label := Label.new()
	volume_label.text = "Volumen general"
	page_content.add_child(volume_label)
	var volume := HSlider.new()
	volume.min_value = 0.0
	volume.max_value = 1.0
	volume.step = 0.05
	volume.value = float(_settings.get_value("audio", "master_volume", 1.0))
	volume.value_changed.connect(_on_volume_changed)
	page_content.add_child(volume)
	var mute := CheckButton.new()
	mute.text = "Silenciar sonido"
	mute.button_pressed = bool(_settings.get_value("audio", "muted", false))
	mute.toggled.connect(_on_mute_changed)
	page_content.add_child(mute)

func _on_volume_changed(value: float) -> void:
	_settings.set_value("audio", "master_volume", value)
	_settings.save("user://settings.cfg")
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(value, 0.001)))

func _on_mute_changed(enabled: bool) -> void:
	_settings.set_value("audio", "muted", enabled)
	_settings.save("user://settings.cfg")
	AudioServer.set_bus_mute(0, enabled)

func _on_achievements_pressed() -> void:
	_open_page("LOGROS", "El registro de logros y recompensas todavía debe implementarse.")

func _on_account_pressed() -> void:
	_open_page("CUENTA", "La cuenta y la sincronización en la nube requieren terminar la configuración de autenticación. Tus partidas locales no necesitan iniciar sesión.")

func _on_store_pressed() -> void:
	_open_page("TIENDA", "El catálogo y las compras todavía deben integrarse. No se realizan cobros desde esta versión.")

func _on_premium_pressed() -> void:
	_open_page("PREMIUM", "Las suscripciones y beneficios Premium todavía deben implementarse. No hay pagos activos.")

func _on_community_pressed() -> void:
	_open_page("COMUNIDAD", "La comunidad y los servidores todavía necesitan configurarse.")

func _on_help_pressed() -> void:
	_open_page("AYUDA", "Tocá JUGAR para entrar al mundo. Usá el control táctil para moverte y los controles de acción para interactuar. Tus mundos se guardan en el dispositivo.")

func _on_update_pressed() -> void:
	if not UpdateManager.package_url.is_empty():
		UpdateManager.open_update_page()
	else:
		_open_page("ACTUALIZACIÓN", "Todavía no hay un instalador publicado.")

func _on_exit_pressed() -> void:
	get_tree().quit()
