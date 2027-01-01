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
var _play_requested := false
var _scene_loading := false
var _loading_overlay: ColorRect
var _loading_label: Label
var _character_config := ConfigFile.new()
var _creator_controls: Dictionary = {}
var _clothing_button: Button
var _network_peer: ENetMultiplayerPeer
var _network_mode := "wifi"
var _network_address_input: LineEdit
var _network_port_input: SpinBox
var _network_connecting := false
const CHARACTER_CONFIG_PATH := "user://character_2027.cfg"
const GAMEPLAY_SCENE := "res://scenes/gameplay.tscn"

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_hotspots()

func _ready() -> void:
	_settings.load("user://settings.cfg")
	_build_hotspots()
	UpdateManager.check_finished.connect(_on_update_check_finished)
	multiplayer.connected_to_server.connect(_on_network_connected_to_server)
	multiplayer.connection_failed.connect(_on_network_connection_failed)
	multiplayer.server_disconnected.connect(_on_network_server_disconnected)
	if UpdateManager.check_complete:
		_on_update_check_finished(UpdateManager.update_required, "Versión comprobada.")
	else:
		_show_status("Comprobando actualizaciones…")

func _process(_delta: float) -> void:
	if not _scene_loading:
		return
	var progress: Array = [0.0]
	var load_status := ResourceLoader.load_threaded_get_status(GAMEPLAY_SCENE, progress)
	if _loading_label != null:
		var percent := int(round(float(progress[0]) * 100.0)) if not progress.is_empty() else 0
		_loading_label.text = "PREPARANDO EL MUNDO… " + str(percent) + "%"
	if load_status == ResourceLoader.THREAD_LOAD_LOADED:
		var packed_scene := ResourceLoader.load_threaded_get(GAMEPLAY_SCENE) as PackedScene
		_scene_loading = false
		if packed_scene == null:
			_show_loading_error("No se pudo preparar la escena del mundo.")
			return
		var change_error := get_tree().change_scene_to_packed(packed_scene)
		if change_error != OK:
			_show_loading_error("No se pudo abrir el mundo. Código: " + str(change_error))
	elif load_status == ResourceLoader.THREAD_LOAD_FAILED or load_status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_scene_loading = false
		_show_loading_error("Falló la carga del mundo. Volvé a intentarlo.")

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
	_add_clothing_button()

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

	_loading_overlay = ColorRect.new()
	_loading_overlay.name = "LoadingOverlay"
	_loading_overlay.color = Color(0.015, 0.025, 0.02, 0.94)
	_loading_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_loading_overlay.visible = false
	add_child(_loading_overlay)
	_loading_label = Label.new()
	_loading_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loading_label.add_theme_font_size_override("font_size", 24)
	_loading_label.add_theme_color_override("font_color", Color(0.82, 0.96, 0.60))
	_loading_overlay.add_child(_loading_label)

func _add_clothing_button() -> void:
	_clothing_button = Button.new()
	_clothing_button.name = "ClothingGalleryButton"
	_clothing_button.text = "VESTIMENTA"
	_clothing_button.anchor_left = 1.0
	_clothing_button.anchor_top = 1.0
	_clothing_button.anchor_right = 1.0
	_clothing_button.anchor_bottom = 1.0
	_clothing_button.offset_left = -190.0
	_clothing_button.offset_top = -76.0
	_clothing_button.offset_right = -18.0
	_clothing_button.offset_bottom = -18.0
	_clothing_button.add_theme_font_size_override("font_size", 18)
	_clothing_button.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.28, 0.12, 0.96)
	style.border_color = Color(0.72, 0.9, 0.42, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	_clothing_button.add_theme_stylebox_override("normal", style)
	_clothing_button.pressed.connect(_open_clothing_gallery)
	add_child(_clothing_button)

func _open_clothing_gallery() -> void:
	_open_page("GALERÍA DE VESTIMENTA", "Elegí la apariencia de tu personaje. La selección se guarda para tus próximas partidas.")
	var config := ConfigFile.new()
	config.load(CHARACTER_CONFIG_PATH)
	var selected := str(config.get_value("character", "skin_id", "Personalizado"))
	var status := Label.new()
	status.text = "Vestimenta seleccionada: " + selected
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page_content.add_child(status)
	_add_page_button("STEVE", func(): _select_skin("Steve"))
	_add_page_button("HEROBRINE", func(): _select_skin("Herobrine"))
	_add_page_button("PERSONALIZADO", func(): _select_skin("Personalizado"))

func _select_skin(skin_id: String) -> void:
	var config := ConfigFile.new()
	config.load(CHARACTER_CONFIG_PATH)
	config.set_value("character", "skin_id", skin_id)
	var error := config.save(CHARACTER_CONFIG_PATH)
	if error != OK:
		_open_page("NO SE PUDO GUARDAR", "No se pudo guardar la vestimenta. Código: " + str(error))
		return
	_open_page("VESTIMENTA GUARDADA", "Tu personaje usará la skin " + skin_id + " al entrar al mundo.")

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
	if _play_requested:
		_play_requested = false
		if required:
			_loading_overlay.visible = false
			_open_page("ACTUALIZACIÓN REQUERIDA", "Instalá la actualización antes de entrar al mundo.")
		else:
			_open_character_creator()
		return
	if required:
		_open_page("ACTUALIZACIÓN OBLIGATORIA", "Se requiere la versión " + UpdateManager.latest_version + ".\n" + UpdateManager.release_notes)
		if not UpdateManager.package_url.is_empty():
			_add_page_button("ABRIR ACTUALIZACIÓN", _on_update_pressed)
	else:
		_show_status(message)

func _on_play_pressed() -> void:
	if _scene_loading or _play_requested:
		return
	# La verificación online no debe bloquear el modo individual.
	# Si ya se confirmó una actualización obligatoria, se informa al usuario.
	if UpdateManager.check_complete and UpdateManager.update_required:
		_open_page("ACTUALIZACIÓN REQUERIDA", "Instalá la actualización antes de entrar al mundo.")
		return
	_open_character_creator()

func _start_game_loading() -> void:
	if _scene_loading:
		return
	# Si la consulta terminó y confirmó una versión obligatoria, respetarla.
	# Si Internet falla o tarda, permitir jugar con la versión instalada.
	if UpdateManager.check_complete and UpdateManager.update_required:
		if _loading_overlay != null:
			_loading_overlay.visible = false
		_open_page("ACTUALIZACIÓN REQUERIDA", "Instalá la actualización antes de entrar al mundo.")
		return
	_show_loading("PREPARANDO EL MUNDO…")
	var request_error := ResourceLoader.load_threaded_request(GAMEPLAY_SCENE, "PackedScene", true)
	if request_error != OK:
		_show_loading_error("No se pudo iniciar la carga del mundo. Código: " + str(request_error))
		return
	_scene_loading = true

func _open_character_creator() -> void:
	for child in page_content.get_children():
		page_content.remove_child(child)
		child.queue_free()
	page_layer.visible = true
	_character_config = ConfigFile.new()
	_character_config.load(CHARACTER_CONFIG_PATH)
	var heading := Label.new()
	heading.text = "CREÁ TU PERSONAJE"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 25)
	heading.add_theme_color_override("font_color", Color(0.78, 0.95, 0.48))
	page_content.add_child(heading)
	var intro := Label.new()
	intro.text = "Personalizá tu aspecto. Empezás sin armadura ni armas: vas a conseguir y fabricar tu equipo durante la aventura."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page_content.add_child(intro)
	_creator_controls.clear()
	_add_creator_option("Piel", "skin", ["Clara", "Media", "Morena", "Oscura"], "Media")
	_add_creator_option("Cabello", "hair", ["Corto", "Largo", "Rizado", "Rapado"], "Corto")
	_add_creator_option("Color de ropa", "outfit", ["Azul", "Verde", "Rojo", "Negro", "Violeta"], "Azul")
	var note := Label.new()
	note.text = "Tu inventario y tus mundos guardados se mantienen separados de esta configuración."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override("font_color", Color(0.78, 0.84, 0.72))
	page_content.add_child(note)
	_add_page_button("CONFIRMAR Y JUGAR", _confirm_character)
	_add_page_button("VOLVER AL MENÚ", _close_page)

func _add_creator_option(caption: String, key: String, choices: Array, fallback: String) -> void:
	var label := Label.new()
	label.text = caption
	page_content.add_child(label)
	var selector := OptionButton.new()
	selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for choice in choices:
		selector.add_item(str(choice))
	var saved := str(_character_config.get_value("character", key, fallback))
	var selected := choices.find(saved)
	selector.select(selected if selected >= 0 else choices.find(fallback))
	page_content.add_child(selector)
	_creator_controls[key] = selector

func _confirm_character() -> void:
	for key in _creator_controls:
		var selector: OptionButton = _creator_controls[key]
		_character_config.set_value("character", key, selector.get_item_text(selector.get_selected()))
	var save_error := _character_config.save(CHARACTER_CONFIG_PATH)
	if save_error != OK:
		_open_page("NO SE PUDO GUARDAR", "No se pudo guardar tu personaje. Código: " + str(save_error))
		return
	_start_game_loading()

func _show_loading(message: String) -> void:
	if _loading_label != null:
		_loading_label.text = message
	if _loading_overlay != null:
		_loading_overlay.visible = true

func _show_loading_error(message: String) -> void:
	if _loading_overlay != null:
		_loading_overlay.visible = false
	_open_page("NO SE PUDO INICIAR", message)

func _on_multiplayer_pressed() -> void:
	_open_page("MULTIJUGADOR", "Elegí cómo querés conectarte. El modo individual sigue disponible desde JUGAR.")
	_add_page_button("JUGAR CON INTERNET", func(): _open_network_setup("internet"))
	_add_page_button("JUGAR SIN INTERNET · WI-FI LOCAL", func(): _open_network_setup("wifi"))
	_add_page_button("VOLVER AL MENÚ", _close_page)

func _open_network_setup(mode: String) -> void:
	_network_mode = mode
	var title := "PARTIDA POR INTERNET" if mode == "internet" else "PARTIDA POR WI-FI LOCAL"
	var description := ""
	if mode == "internet":
		description = "Conectate usando la dirección pública del anfitrión. Para alojar desde una casa se necesita abrir/redirigir el puerto UDP indicado en el router. Esta versión prepara la conexión ENet directa; todavía falta sincronizar el mundo y los jugadores."
	else:
		description = "Conectá ambos dispositivos a la misma red Wi-Fi. No hace falta que esa red tenga Internet. El anfitrión crea la partida y comparte su IP local y el puerto."
	_open_page(title, description)

	if mode == "wifi":
		var addresses := _get_local_ipv4_addresses()
		var ip_label := Label.new()
		ip_label.text = "IP local de este dispositivo: " + (", ".join(addresses) if not addresses.is_empty() else "No se detectó una IP Wi-Fi.")
		ip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page_content.add_child(ip_label)

	var address_label := Label.new()
	address_label.text = "Dirección IP o dominio del anfitrión (para unirse)"
	page_content.add_child(address_label)
	_network_address_input = LineEdit.new()
	_network_address_input.placeholder_text = "Ej.: 192.168.1.20 o servidor.ejemplo.com"
	_network_address_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_content.add_child(_network_address_input)

	var port_label := Label.new()
	port_label.text = "Puerto UDP"
	page_content.add_child(port_label)
	_network_port_input = SpinBox.new()
	_network_port_input.min_value = 1024
	_network_port_input.max_value = 65535
	_network_port_input.step = 1
	_network_port_input.value = 24567
	page_content.add_child(_network_port_input)

	_add_page_button("CREAR PARTIDA (SOY ANFITRIÓN)", _start_network_host)
	_add_page_button("UNIRME A UNA PARTIDA", _join_network_game)
	_add_page_button("VOLVER", _on_multiplayer_pressed)

func _get_local_ipv4_addresses() -> PackedStringArray:
	var result := PackedStringArray()
	for address in IP.get_local_addresses():
		if address.count(".") == 3 and not address.begins_with("127.") and not result.has(address):
			result.append(address)
	return result

func _start_network_host() -> void:
	var port := int(_network_port_input.value) if _network_port_input != null else 24567
	_disconnect_multiplayer()
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(port, 8)
	if error != OK:
		_open_page("NO SE PUDO CREAR LA PARTIDA", "No se pudo abrir el puerto UDP " + str(port) + ". Código: " + str(error))
		return
	_network_peer = peer
	multiplayer.multiplayer_peer = _network_peer
	var addresses := _get_local_ipv4_addresses()
	var address_text := ", ".join(addresses) if not addresses.is_empty() else "IP local no disponible"
	var mode_text := "Internet: configurá el reenvío UDP del puerto en el router y compartí tu IP pública." if _network_mode == "internet" else "Compartí la IP local con quienes estén conectados a la misma Wi-Fi."
	_open_page("SALA ABIERTA", "La conexión ENet está escuchando en el puerto " + str(port) + ".\nIP local: " + address_text + "\n" + mode_text + "\n\nLos cambios de bloques del mundo se sincronizan entre anfitrión y clientes. La sincronización de personajes, criaturas, inventarios y cofres sigue pendiente.")
	_add_page_button("ENTRAR AL MUNDO", _start_game_loading)
	_add_page_button("CERRAR SALA", _disconnect_and_return)

func _join_network_game() -> void:
	var address := _network_address_input.text.strip_edges() if _network_address_input != null else ""
	var port := int(_network_port_input.value) if _network_port_input != null else 24567
	if address.is_empty():
		_open_page("FALTA LA DIRECCIÓN", "Escribí la IP local del anfitrión o su dirección pública.")
		return
	_disconnect_multiplayer()
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, port)
	if error != OK:
		_open_page("NO SE PUDO CONECTAR", "No se pudo iniciar la conexión. Revisá la dirección y el puerto. Código: " + str(error))
		return
	_network_peer = peer
	multiplayer.multiplayer_peer = _network_peer
	_network_connecting = true
	_open_page("CONECTANDO…", "Intentando conectar con " + address + ":" + str(port) + ".")
	_add_page_button("CANCELAR", _disconnect_and_return)

func _on_network_connected_to_server() -> void:
	_network_connecting = false
	_open_page("CONEXIÓN ESTABLECIDA", "Conexión ENet lista. Al entrar al mundo se solicitará una copia de los bloques al anfitrión. La sincronización de personajes, criaturas, inventarios y cofres sigue pendiente.")
	_add_page_button("ENTRAR AL MUNDO", _start_game_loading)
	_add_page_button("DESCONECTAR", _disconnect_and_return)

func _on_network_connection_failed() -> void:
	_network_connecting = false
	_disconnect_multiplayer()
	_open_page("NO SE PUDO CONECTAR", "No se encontró el anfitrión. Comprobá que ambos dispositivos estén en la misma Wi-Fi (modo local), o que la IP pública y el puerto UDP estén accesibles (modo Internet).")

func _on_network_server_disconnected() -> void:
	_network_connecting = false
	_disconnect_multiplayer()
	_open_page("SE PERDIÓ LA CONEXIÓN", "El anfitrión cerró la partida o se interrumpió la conexión.")

func _disconnect_multiplayer() -> void:
	_network_connecting = false
	if _network_peer != null:
		_network_peer.close()
		_network_peer = null
	multiplayer.multiplayer_peer = null

func _disconnect_and_return() -> void:
	_disconnect_multiplayer()
	_on_multiplayer_pressed()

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
