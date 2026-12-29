extends CanvasLayer
class_name OnlineChatOverlay

const SETTINGS_PATH := "user://online_chat_settings.cfg"
const BLOCK_LIST_PATH := "user://online_chat_blocks.json"
const MAX_LOCAL_MESSAGES := 80

var socket := WebSocketPeer.new()
var endpoint := ""
var firebase_token := ""
var room_id := ""
var player_uid := ""
var display_name := "Jugador"
var connected := false
var authenticated := false
var muted_uids: Array[String] = []
var blocked_uids: Array[String] = []
var players: Dictionary = {}
var message_log: RichTextLabel
var status_label: Label
var message_input: LineEdit
var players_box: VBoxContainer
var panel: PanelContainer
var mic_button: Button
var voice_enabled := false

func _ready() -> void:
	_load_local_lists()
	_build_interface()
	set_process(true)

func _process(_delta: float) -> void:
	socket.poll()
	var state := socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		if not connected:
			connected = true
			_send_auth()
		while socket.get_available_packet_count() > 0:
			var raw := socket.get_packet().get_string_from_utf8()
			_handle_packet(raw)
	elif state == WebSocketPeer.STATE_CLOSED:
		if connected or authenticated:
			connected = false
			authenticated = false
			_set_status("Desconectado del chat")
	if voice_enabled:
		voice_enabled = false
		_update_voice_button()

func _build_interface() -> void:
	var toggle := Button.new()
	toggle.name = "ChatToggle"
	toggle.text = "CHAT"
	toggle.position = Vector2(18, 110)
	toggle.size = Vector2(94, 42)
	toggle.set_anchors_preset(Control.PRESET_TOP_LEFT)
	toggle.pressed.connect(_toggle_panel)
	add_child(toggle)

	panel = PanelContainer.new()
	panel.name = "ChatPanel"
	panel.position = Vector2(18, 158)
	panel.size = Vector2(370, 420)
	panel.visible = false
	panel.custom_minimum_size = Vector2(320, 360)
	add_child(panel)

	var layout := VBoxContainer.new()
	panel.add_child(layout)
	var header := HBoxContainer.new()
	layout.add_child(header)
	var title := Label.new()
	title.text = "CHAT DE PARTIDA"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close := Button.new()
	close.text = "X"
	close.pressed.connect(func(): panel.hide())
	header.add_child(close)

	status_label = Label.new()
	status_label.text = "Sin sesión online. Se necesita iniciar sesión con Google."
	layout.add_child(status_label)

	message_log = RichTextLabel.new()
	message_log.bbcode_enabled = true
	message_log.scroll_following = true
	message_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	message_log.custom_minimum_size = Vector2(300, 210)
	layout.add_child(message_log)

	var send_row := HBoxContainer.new()
	layout.add_child(send_row)
	message_input = LineEdit.new()
	message_input.placeholder_text = "Escribí un mensaje..."
	message_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message_input.max_length = 300
	message_input.text_submitted.connect(_on_message_submitted)
	send_row.add_child(message_input)
	var send_button := Button.new()
	send_button.text = "ENVIAR"
	send_button.pressed.connect(_send_message)
	send_row.add_child(send_button)

	var controls := HBoxContainer.new()
	layout.add_child(controls)
	mic_button = Button.new()
	mic_button.text = "VOZ: DESACTIVADA"
	mic_button.disabled = true
	mic_button.tooltip_text = "La voz se habilitará al integrar WebRTC nativo y el permiso Android."
	mic_button.pressed.connect(_toggle_voice)
	controls.add_child(mic_button)
	var refresh_button := Button.new()
	refresh_button.text = "JUGADORES"
	refresh_button.pressed.connect(_refresh_players)
	controls.add_child(refresh_button)

	players_box = VBoxContainer.new()
	layout.add_child(players_box)
	_add_system_message("El chat funciona solo al conectar con un servidor autorizado.")

func _toggle_panel() -> void:
	panel.visible = not panel.visible

func _set_status(value: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = value

func _add_system_message(value: String) -> void:
	if is_instance_valid(message_log):
		message_log.append_text("[color=gray]• " + value + "[/color]\n")
		_trim_log()

func _trim_log() -> void:
	var lines := message_log.get_parsed_text().split("\n")
	if lines.size() > MAX_LOCAL_MESSAGES:
		message_log.clear()
		for line in lines.slice(lines.size() - MAX_LOCAL_MESSAGES):
			if not line.is_empty():
				message_log.append_text(line + "\n")

func start_session(server_url: String, id_token: String, game_room: String, uid: String, player_name: String) -> bool:
	if server_url.is_empty() or id_token.is_empty() or game_room.is_empty() or uid.is_empty():
		_set_status("Falta autenticación o datos de sala. Chat online deshabilitado.")
		return false
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN or socket.get_ready_state() == WebSocketPeer.STATE_CONNECTING:
		socket.close()
	endpoint = server_url
	firebase_token = id_token
	room_id = game_room
	player_uid = uid
	display_name = player_name.left(24)
	var err := socket.connect_to_url(endpoint)
	if err != OK:
		_set_status("No se pudo iniciar la conexión: " + error_string(err))
		return false
	_set_status("Conectando al servidor...")
	return true

func end_session() -> void:
	if socket.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		socket.close()
	connected = false
	authenticated = false
	voice_enabled = false
	_update_voice_button()
	_set_status("Sesión de chat cerrada")

func _send_auth() -> void:
	var payload := {
		"type": "auth",
		"token": firebase_token,
		"room_id": room_id,
		"display_name": display_name,
		"blocked_uids": blocked_uids
	}
	_send_packet(payload)

func _send_message(_unused: String = "") -> void:
	var value := message_input.text.strip_edges()
	if value.is_empty():
		return
	if value.length() > 300:
		_add_system_message("El mensaje supera el límite de 300 caracteres.")
		return
	if not authenticated:
		_add_system_message("No estás conectado a una sala autenticada.")
		return
	if _send_packet({"type": "chat_message", "text": value}):
		message_input.clear()

func _on_message_submitted(value: String) -> void:
	_send_message(value)

func _send_packet(payload: Dictionary) -> bool:
	if socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return false
	var err := socket.send_text(JSON.stringify(payload))
	if err != OK:
		_add_system_message("No se pudo enviar el mensaje.")
		return false
	return true

func _handle_packet(raw: String) -> void:
	var parsed: Variant = JSON.parse_string(raw)
	if not parsed is Dictionary:
		return
	var packet: Dictionary = parsed
	match str(packet.get("type", "")):
		"auth_ok":
			authenticated = true
			_set_status("Conectado · sala " + room_id)
			_add_system_message("Te conectaste al chat.")
		"auth_error":
			authenticated = false
			_set_status("Autenticación rechazada: " + str(packet.get("reason", "error")))
			socket.close()
		"chat_message":
			var sender := str(packet.get("uid", ""))
			if sender == player_uid or blocked_uids.has(sender):
				return
			var name := _safe_bbcode(str(packet.get("display_name", "Jugador")))
			var body := _safe_bbcode(str(packet.get("text", "")))
			message_log.append_text("[b]" + name + ":[/b] " + body + "\n")
			_trim_log()
		"player_joined":
			var uid := str(packet.get("uid", ""))
			players[uid] = str(packet.get("display_name", "Jugador"))
			_refresh_players()
		"player_left":
			players.erase(str(packet.get("uid", "")))
			_refresh_players()
		"room_members":
			players.clear()
			for member in packet.get("players", []):
				if member is Dictionary:
					players[str(member.get("uid", ""))] = str(member.get("display_name", "Jugador"))
			_refresh_players()
		"voice_signal":
			# Relay reservado para WebRTC. No se procesa audio hasta integrar el plugin nativo.
			pass
		"error":
			_add_system_message(str(packet.get("message", "Error del servidor.")))

func _safe_bbcode(value: String) -> String:
	return value.replace("[", "[lb]").replace("]", "[rb]")

func _refresh_players() -> void:
	if not is_instance_valid(players_box):
		return
	for child in players_box.get_children():
		child.queue_free()
	var heading := Label.new()
	heading.text = "Jugadores conectados"
	players_box.add_child(heading)
	for uid in players.keys():
		if uid == player_uid:
			continue
		var row := HBoxContainer.new()
		players_box.add_child(row)
		var name_label := Label.new()
		name_label.text = str(players[uid])
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var mute := Button.new()
		mute.text = "ACTIVAR VOZ" if muted_uids.has(uid) else "SILENCIAR VOZ"
		mute.tooltip_text = "Preferencia guardada para cuando el chat de voz esté habilitado."
		mute.pressed.connect(_toggle_mute.bind(uid))
		row.add_child(mute)
		var block := Button.new()
		block.text = "DESBLOQ." if blocked_uids.has(uid) else "BLOQUEAR"
		block.pressed.connect(_toggle_block.bind(uid))
		row.add_child(block)

func _toggle_mute(uid: String) -> void:
	if muted_uids.has(uid):
		muted_uids.erase(uid)
	else:
		muted_uids.append(uid)
	_save_local_lists()
	_refresh_players()
	_add_system_message("Preferencia de audio actualizada para " + str(players.get(uid, "jugador")) + ".")

func _toggle_block(uid: String) -> void:
	if blocked_uids.has(uid):
		blocked_uids.erase(uid)
	else:
		blocked_uids.append(uid)
	_save_local_lists()
	_send_packet({"type": "update_blocks", "blocked_uids": blocked_uids})
	_refresh_players()
	_add_system_message("Bloqueo actualizado. Se ocultarán sus mensajes.")

func _load_local_lists() -> void:
	var file := FileAccess.open(BLOCK_LIST_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		for uid in parsed.get("muted", []):
			muted_uids.append(str(uid))
		for uid in parsed.get("blocked", []):
			blocked_uids.append(str(uid))

func _save_local_lists() -> void:
	var file := FileAccess.open(BLOCK_LIST_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({"muted": muted_uids, "blocked": blocked_uids}))

func _toggle_voice() -> void:
	# La transmisión permanece deshabilitada hasta integrar WebRTC nativo.
	voice_enabled = false
	_update_voice_button()

func _update_voice_button() -> void:
	if is_instance_valid(mic_button):
		mic_button.text = "VOZ: DESACTIVADA"
		mic_button.disabled = true
