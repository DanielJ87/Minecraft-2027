extends CharacterBody3D
class_name VoxelPlayer

@export var walk_speed := 5.0
@export var jump_velocity := 5.5
@export var mouse_sensitivity := 0.0025
@export var reach := 6.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

const INVENTORY_PATH := "user://inventory_2027.json"
const PLAYER_STATE_PATH := "user://player_state_2027.json"
const PLAYER_AUTOSAVE_INTERVAL := 15.0
const BLOCK_NAMES := ["", "Césped", "Tierra", "Piedra", "Madera", "Hojas", "Arena", "Nieve", "Agua", "Tablones", "Ladrillos de piedra", "Palos", "Mesa de trabajo", "Carne", "Espada de madera", "Espada de piedra", "Cuero", "Casco de cuero", "Pechera de cuero", "Botas de cuero", "Pico de madera", "Pico de piedra", "Hacha de madera", "Hacha de piedra", "Mineral de carbón", "Mineral de cobre", "Mineral de hierro", "Mineral de oro", "Mineral de diamante", "Horno", "Lingote de carbón", "Lingote de cobre", "Lingote de hierro", "Lingote de oro", "Casco de hierro", "Pechera de hierro", "Botas de hierro", "Pico de hierro", "Hacha de hierro", "Espada de hierro", "Cofre antiguo", "Trigo", "Esmeralda", "Pan", "Cultivo de trigo", "Tierra de cultivo", "Lana", "Mineral de plata", "Mineral de rubí", "Mineral de amatista", "Mineral de cobalto", "Basalto", "Piedra cristalina", "Marco dimensional", "Portal dimensional", "Mineral de brasa", "Cristal celeste", "Mineral de lapislázuli", "Mineral de obsidiana", "Mineral de piedra lunar", "Roca del abismo", "Piedra abisal", "Mineral de sombra", "Cristal del vacío", "Corazón de Ceniza", "Núcleo Celeste", "Corazón del Abismo", "Hoja de Brasa", "Lanza Celeste", "Filo del Vacío", "Llave antigua", "Trampa de púas", "Puerta sellada", "Vidrio", "Arenisca", "Madera oscura", "Piedra pulida", "Ladrillo de madera oscura", "Vidrio reforzado", "Piedra tallada", "Escalera de madera", "Escalera de piedra", "Escalera de madera oscura", "Puerta de madera", "Puerta abierta"]
const STARTER_ITEMS := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
const PLACEABLE_BLOCKS := [1, 2, 3, 4, 5, 6, 7, 9, 10, 12, 24, 25, 26, 27, 28, 29, 40, 44, 47, 48, 49, 50, 51, 52, 55, 56, 57, 58, 59, 60, 61, 62, 63, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83]
const RECIPES := [
	{"name": "4 tablones", "needs": {4: 1}, "output": 9, "amount": 4},
	{"name": "4 palos", "needs": {9: 2}, "output": 11, "amount": 4},
	{"name": "4 ladrillos de piedra", "needs": {3: 4}, "output": 10, "amount": 4},
	{"name": "Mesa de trabajo", "needs": {9: 4}, "output": 12, "amount": 1},
	{"name": "Espada de madera", "needs": {9: 2, 11: 1}, "output": 14, "amount": 1},
	{"name": "Espada de piedra", "needs": {3: 2, 11: 1}, "output": 15, "amount": 1},
	{"name": "Casco de cuero", "needs": {16: 5}, "output": 17, "amount": 1},
	{"name": "Pechera de cuero", "needs": {16: 8}, "output": 18, "amount": 1},
	{"name": "Botas de cuero", "needs": {16: 4}, "output": 19, "amount": 1},
	{"name": "Pico de madera", "needs": {9: 3, 11: 2}, "output": 20, "amount": 1},
	{"name": "Pico de piedra", "needs": {3: 3, 11: 2}, "output": 21, "amount": 1},
	{"name": "Hacha de madera", "needs": {9: 3, 11: 2}, "output": 22, "amount": 1},
	{"name": "Hacha de piedra", "needs": {3: 3, 11: 2}, "output": 23, "amount": 1},
	{"name": "Horno", "needs": {3: 8}, "output": 29, "amount": 1},
	{"name": "Fundir cobre", "needs": {25: 1, 24: 1}, "output": 31, "amount": 1, "station": "furnace"},
	{"name": "Fundir hierro", "needs": {26: 1, 24: 1}, "output": 32, "amount": 1, "station": "furnace"},
	{"name": "Fundir oro", "needs": {27: 1, 24: 1}, "output": 33, "amount": 1, "station": "furnace"},
	{"name": "Casco de hierro", "needs": {32: 5}, "output": 34, "amount": 1},
	{"name": "Pechera de hierro", "needs": {32: 8}, "output": 35, "amount": 1},
	{"name": "Botas de hierro", "needs": {32: 4}, "output": 36, "amount": 1},
	{"name": "Pico de hierro", "needs": {32: 3, 11: 2}, "output": 37, "amount": 1},
	{"name": "Hacha de hierro", "needs": {32: 3, 11: 2}, "output": 38, "amount": 1},
	{"name": "Espada de hierro", "needs": {32: 2, 11: 1}, "output": 39, "amount": 1},
	{"name": "Hoja de Brasa", "needs": {64: 1, 55: 3, 11: 2}, "output": 67, "amount": 1},
	{"name": "Lanza Celeste", "needs": {65: 1, 56: 3, 11: 2}, "output": 68, "amount": 1},
	{"name": "Filo del Vacío", "needs": {66: 1, 63: 3, 11: 2}, "output": 69, "amount": 1},
	{"name": "4 bloques de vidrio", "needs": {6: 4, 24: 1}, "output": 73, "amount": 4, "station": "furnace"},
	{"name": "4 bloques de arenisca", "needs": {6: 4}, "output": 74, "amount": 4},
	{"name": "4 tablones de madera oscura", "needs": {4: 2}, "output": 75, "amount": 4},
	{"name": "4 bloques de piedra pulida", "needs": {3: 4}, "output": 76, "amount": 4},
	{"name": "4 ladrillos de madera oscura", "needs": {75: 4}, "output": 77, "amount": 4},
	{"name": "4 bloques de vidrio reforzado", "needs": {73: 4, 32: 1}, "output": 78, "amount": 4, "station": "furnace"},
	{"name": "4 bloques de piedra tallada", "needs": {76: 4}, "output": 79, "amount": 4},
	{"name": "4 escaleras de madera", "needs": {9: 6}, "output": 80, "amount": 4},
	{"name": "4 escaleras de piedra", "needs": {3: 6}, "output": 81, "amount": 4},
	{"name": "4 escaleras de madera oscura", "needs": {75: 6}, "output": 82, "amount": 4},
	{"name": "Puerta de madera", "needs": {9: 6, 11: 2}, "output": 83, "amount": 1}
]

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
const REMOTE_PLAYER_SCRIPT = preload("res://scripts/remote_player.gd")
const NETWORK_SYNC_INTERVAL := 0.09
var network_sync_timer := 0.0
var remote_players: Dictionary = {}
var network_skin := "Media"
var network_hair := "Corto"
var network_outfit := "Azul"
const WATER_KIND := 8
var world_node: Node3D
var touch_look_id := -1
var last_touch_position := Vector2.ZERO
var mobile_move := Vector2.ZERO
var mobile_jump := false
var mobile_run := false
var mobile_crouch := false
var mobile_defend := false
var mobile_mining := false
var mobile_mining_timer := 0.0
var gamepad_run := false
var gamepad_crouch := false
var gamepad_defend := false
var gamepad_mining := false
var selected_block_kind := 1
var inventory: Array[int] = []
var selected_label: Label
var inventory_label: Label
var health_label: Label
var health := 20
const MAX_HEALTH := 20
var hunger := 20
const MAX_HUNGER := 20
var hunger_tick_timer := 0.0
var regeneration_timer := 0.0
var hunger_label: Label
var player_autosave_timer := 0.0
var damage_cooldown := 0.0
var attack_cooldown := 0.0
var armor_points := 0
var equipped_armor := {"head": 0, "chest": 0, "feet": 0}
var item_durability: Dictionary = {}
var armor_label: Label
var mining_target := Vector3i(2147483647, 2147483647, 2147483647)
var mining_hits := 0
var mining_label: Label
const ATTACK_DAMAGE := 4
const ATTACK_RANGE := 3.2
var recipe_label: Label
var recipe_index := 0
var joystick_base: Panel
var joystick_knob: Panel
var joystick_touch_id := -1
var joystick_radius := 39.0
var gamepad_buttons: Dictionary = {}
var joystick_scale := 1.0
var controls_opacity := 0.88
var joystick_offset := Vector2.ZERO
var controls_settings: AcceptDialog
var edit_controls_mode := false
var button_layouts: Dictionary = {}
var active_button_drags: Dictionary = {}
var chest_panel: PanelContainer
var chest_title: Label
var chest_rows: VBoxContainer
var chest_loot: Dictionary = {}
var current_chest_key := ""
var inventory_panel: PanelContainer
var inventory_grid: GridContainer
var inventory_status: Label
var inventory_open := false
const CHEST_SAVE_PATH := "user://chests_2027.json"
const CONTROLS_CONFIG := "user://controls_2027.cfg"

func _ready() -> void:
	world_node = get_parent().get_node_or_null("World")
	inventory = STARTER_ITEMS.duplicate()
	_load_inventory()
	_load_chest_storage()
	_load_player_state()
	_load_network_appearance()
	_create_local_player_visual()
	camera.position = Vector3(0.0, 0.15, 4.5)
	camera.rotation.x = deg_to_rad(10.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_load_controls_config()
	if multiplayer.peer_connected.is_connected(_on_remote_peer_connected) == false:
		multiplayer.peer_connected.connect(_on_remote_peer_connected)
	if multiplayer.peer_disconnected.is_connected(_on_remote_peer_disconnected) == false:
		multiplayer.peer_disconnected.connect(_on_remote_peer_disconnected)
	if multiplayer.multiplayer_peer != null and not multiplayer.is_server():
		call_deferred("_send_network_state")
	# Los controles táctiles ahora se crean desde MobileControls en gameplay.tscn.
	# Evita duplicar controles y mantiene el HUD independiente del jugador.
	# Respaldo: si MobileControls no llegó a crear su interfaz (por ejemplo,
	# por un fallo de inicialización), el jugador genera el HUD táctil propio.
	call_deferred("_ensure_mobile_hud")


func _ensure_mobile_hud() -> void:
	if not _is_mobile_platform():
		return
	var scene_root := get_parent()
	# MobileControls puede estar inicializándose mediante call_deferred().
	# Comprobar el nodo raíz evita crear el HUD de respaldo antes de que
	# aparezca TouchControls y terminar mostrando dos juegos de botones.
	if scene_root != null and scene_root.get_node_or_null("MobileControls") != null:
		return
	push_warning("MobileControls no está en la escena; activando HUD táctil de respaldo.")
	_create_mobile_hud()


func _create_local_player_visual() -> void:
	# Modelo voxel visible del jugador local y cámara en tercera persona.
	var config := ConfigFile.new()
	var skin := "Media"
	var hair := "Corto"
	var skin_id := "Personalizado"
	var outfit := "Azul"
	if config.load("user://character_2027.cfg") == OK:
		skin = str(config.get_value("character", "skin", skin))
		skin_id = str(config.get_value("character", "skin_id", skin_id))
		hair = str(config.get_value("character", "hair", hair))
		outfit = str(config.get_value("character", "outfit", outfit))
	var skin_colors := {"Clara": Color(0.96, 0.78, 0.64), "Media": Color(0.78, 0.57, 0.40), "Morena": Color(0.52, 0.32, 0.21), "Oscura": Color(0.30, 0.19, 0.14)}
	var outfit_colors := {"Azul": Color(0.12, 0.34, 0.82), "Verde": Color(0.16, 0.55, 0.24), "Rojo": Color(0.78, 0.14, 0.12), "Negro": Color(0.12, 0.13, 0.16), "Violeta": Color(0.48, 0.20, 0.68)}
	if skin_id == "Steve":
		skin = "Media"
		outfit = "Azul"
	elif skin_id == "Herobrine":
		skin = "Clara"
		outfit = "Azul"
	var skin_material := StandardMaterial3D.new()
	skin_material.albedo_color = skin_colors.get(skin, skin_colors["Media"])
	var outfit_material := StandardMaterial3D.new()
	outfit_material.albedo_color = outfit_colors.get(outfit, outfit_colors["Azul"])
	var hair_material := StandardMaterial3D.new()
	hair_material.albedo_color = Color(0.16, 0.10, 0.07)
	_add_local_player_box("Torso", Vector3(0.0, 1.02, 0.0), Vector3(0.62, 0.78, 0.30), outfit_material)
	_add_local_player_box("Head", Vector3(0.0, 1.68, 0.0), Vector3(0.48, 0.48, 0.48), skin_material)
	if skin_id == "Herobrine":
		var eyes_material := StandardMaterial3D.new()
		eyes_material.albedo_color = Color(0.95, 0.98, 1.0)
		_add_local_player_box("LeftEye", Vector3(-0.105, 1.70, -0.246), Vector3(0.075, 0.055, 0.018), eyes_material)
		_add_local_player_box("RightEye", Vector3(0.105, 1.70, -0.246), Vector3(0.075, 0.055, 0.018), eyes_material)
	if hair != "Rapado":
		var hair_box := _add_local_player_box("Hair", Vector3(0.0, 1.94, 0.0), Vector3(0.50, 0.12, 0.50), hair_material)
		if hair == "Largo":
			hair_box.position.y = 1.76
			hair_box.scale = Vector3(1.0, 2.1, 1.0)
		elif hair == "Rizado":
			hair_box.scale = Vector3(1.12, 1.25, 1.12)
	_add_local_player_box("LeftArm", Vector3(-0.40, 1.02, 0.0), Vector3(0.22, 0.72, 0.28), outfit_material)
	_add_local_player_box("RightArm", Vector3(0.40, 1.02, 0.0), Vector3(0.22, 0.72, 0.28), outfit_material)
	_add_local_player_box("LeftLeg", Vector3(-0.17, 0.43, 0.0), Vector3(0.27, 0.52, 0.29), outfit_material)
	_add_local_player_box("RightLeg", Vector3(0.17, 0.43, 0.0), Vector3(0.27, 0.52, 0.29), outfit_material)

func _add_local_player_box(node_name: String, local_position: Vector3, dimensions: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	part.mesh = mesh
	part.position = local_position
	part.material_override = material
	add_child(part)
	return part

func _load_network_appearance() -> void:
	var config := ConfigFile.new()
	if config.load("user://character_2027.cfg") == OK:
		network_skin = str(config.get_value("character", "skin_id", "Personalizado"))
		network_hair = str(config.get_value("character", "hair", "Corto"))
		network_outfit = str(config.get_value("character", "outfit", "Azul"))

func _send_network_state() -> void:
	if multiplayer.multiplayer_peer == null:
		return
	var peer_id := multiplayer.get_unique_id()
	if multiplayer.is_server():
		rpc("apply_remote_player_state", peer_id, global_position, rotation.y, head.rotation.x, network_skin, network_hair, network_outfit)
	else:
		rpc_id(1, "submit_player_state", global_position, rotation.y, head.rotation.x, network_skin, network_hair, network_outfit)

@rpc("any_peer", "call_remote", "unreliable")
func submit_player_state(world_position: Vector3, yaw: float, pitch: float, skin: String, hair: String, outfit: String) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id <= 1 or absf(world_position.x) > 10000.0 or absf(world_position.y) > 10000.0 or absf(world_position.z) > 10000.0:
		return
	if not ["Steve", "Herobrine", "Personalizado"].has(skin):
		skin = "Personalizado"
	if not ["Corto", "Largo", "Rizado", "Rapado"].has(hair):
		hair = "Corto"
	if not ["Azul", "Verde", "Rojo", "Negro", "Violeta"].has(outfit):
		outfit = "Azul"
	rpc("apply_remote_player_state", sender_id, world_position, yaw, clampf(pitch, deg_to_rad(-85.0), deg_to_rad(85.0)), skin, hair, outfit)

@rpc("authority", "call_remote", "unreliable")
func apply_remote_player_state(peer_id: int, world_position: Vector3, yaw: float, pitch: float, skin: String, hair: String, outfit: String) -> void:
	if peer_id == multiplayer.get_unique_id():
		return
	var avatar: Node3D = remote_players.get(peer_id)
	if avatar == null or not is_instance_valid(avatar):
		avatar = REMOTE_PLAYER_SCRIPT.new() as Node3D
		avatar.name = "RemotePlayer_" + str(peer_id)
		get_parent().add_child(avatar)
		remote_players[peer_id] = avatar
		avatar.global_position = world_position
	if avatar.has_method("set_appearance"):
		avatar.call("set_appearance", skin, hair, outfit)
	avatar.call("set_network_state", world_position, yaw, pitch)

func _on_remote_peer_connected(_peer_id: int) -> void:
	if multiplayer.is_server():
		_send_network_state()

func _on_remote_peer_disconnected(peer_id: int) -> void:
	if remote_players.has(peer_id):
		var avatar: Node = remote_players[peer_id]
		if is_instance_valid(avatar):
			avatar.queue_free()
		remote_players.erase(peer_id)


func _process(delta: float) -> void:
	player_autosave_timer += delta
	hunger_tick_timer += delta
	regeneration_timer += delta
	if hunger_tick_timer >= 45.0:
		hunger_tick_timer = 0.0
		if hunger > 0:
			hunger -= 1
		else:
			take_damage(1)
		_update_health_hud()
	if regeneration_timer >= 6.0:
		regeneration_timer = 0.0
		if hunger >= 18 and health < MAX_HEALTH:
			hunger = maxi(0, hunger - 1)
			health = mini(MAX_HEALTH, health + 1)
			_update_health_hud()
	if player_autosave_timer >= PLAYER_AUTOSAVE_INTERVAL:
		player_autosave_timer = 0.0
		_save_player_state()
	if mobile_mining or gamepad_mining:
		mobile_mining_timer -= delta
		if mobile_mining_timer <= 0.0:
			break_or_place_block(false)
			mobile_mining_timer = 0.28
	else:
		mobile_mining_timer = 0.0
	if multiplayer.multiplayer_peer != null:
		network_sync_timer += delta
		if network_sync_timer >= NETWORK_SYNC_INTERVAL:
			network_sync_timer = 0.0
			_send_network_state()

func _exit_tree() -> void:
	_save_player_state()
	_save_inventory()
	_save_chest_storage()
	if world_node != null and is_instance_valid(world_node):
		world_node.call("save_world")

func _load_player_state() -> void:
	var data: Variant = _read_player_state_file(PLAYER_STATE_PATH)
	if data == null:
		data = _read_player_state_file(PLAYER_STATE_PATH + ".bak")
	if not data is Dictionary or int(data.get("version", 0)) != 1:
		return
	hunger = clampi(int(data.get("hunger", MAX_HUNGER)), 0, MAX_HUNGER)
	var saved_dimension := clampi(int(data.get("dimension", 0)), 0, 3)
	if world_node != null and int(world_node.call("get_dimension_id")) != saved_dimension:
		if not bool(world_node.call("switch_dimension", saved_dimension)):
			return
	var px := float(data.get("x", 0.0))
	var py := float(data.get("y", 12.0))
	var pz := float(data.get("z", 0.0))
	if not is_finite(px) or not is_finite(py) or not is_finite(pz):
		return
	if absf(px) > 10000.0 or absf(py) > 10000.0 or absf(pz) > 10000.0:
		return
	global_position = Vector3(px, py, pz)
	rotation.y = float(data.get("yaw", 0.0))
	head.rotation.x = clampf(float(data.get("pitch", 0.0)), deg_to_rad(-85.0), deg_to_rad(85.0))
	health = clampi(int(data.get("health", MAX_HEALTH)), 1, MAX_HEALTH)
	velocity = Vector3.ZERO
	_update_health_hud()

func _read_player_state_file(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary or int(parsed.get("version", 0)) != 1:
		return null
	return parsed

func _save_player_state() -> void:
	var dimension := 0
	if world_node != null and is_instance_valid(world_node):
		dimension = int(world_node.call("get_dimension_id"))
	var payload := {
		"version": 1,
		"dimension": dimension,
		"x": global_position.x,
		"y": global_position.y,
		"z": global_position.z,
		"yaw": rotation.y,
		"pitch": head.rotation.x,
		"health": health,
		"hunger": hunger
	}
	var temporary_path := PLAYER_STATE_PATH + ".tmp"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		push_warning("No se pudo guardar la posición del jugador.")
		return
	file.store_string(JSON.stringify(payload))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary_path))
		return
	var target_absolute := ProjectSettings.globalize_path(PLAYER_STATE_PATH)
	var temporary_absolute := ProjectSettings.globalize_path(temporary_path)
	var backup_absolute := ProjectSettings.globalize_path(PLAYER_STATE_PATH + ".bak")
	if FileAccess.file_exists(PLAYER_STATE_PATH):
		if FileAccess.file_exists(PLAYER_STATE_PATH + ".bak"):
			DirAccess.remove_absolute(backup_absolute)
		var backup_error := DirAccess.rename_absolute(target_absolute, backup_absolute)
		if backup_error != OK:
			DirAccess.remove_absolute(temporary_absolute)
			return
	var commit_error := DirAccess.rename_absolute(temporary_absolute, target_absolute)
	if commit_error != OK:
		if FileAccess.file_exists(PLAYER_STATE_PATH + ".bak"):
			DirAccess.rename_absolute(backup_absolute, target_absolute)
		return
	if FileAccess.file_exists(PLAYER_STATE_PATH + ".bak"):
		DirAccess.remove_absolute(backup_absolute)

	# El HUD se crea una sola vez para evitar duplicados.
func _is_mobile_platform() -> bool:
	var platform := OS.get_name()
	return platform == "Android" or platform == "iOS" or OS.has_feature("mobile")

func _create_mobile_hud() -> void:
	if get_node_or_null("MobileHUD") != null:
		return
	var layer := CanvasLayer.new()
	layer.name = "MobileHUD"
	add_child(layer)
	layer.layer = 10
	# Crear primero los controles esenciales para que un fallo posterior del HUD
	# informativo no deje al jugador sin joystick ni botones.
	_create_virtual_joystick(layer)
	var actions := Control.new()
	actions.name = "ActionButtons"
	actions.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	actions.position = Vector2(-212, -300)
	actions.size = Vector2(200, 282)
	layer.add_child(actions)
	_add_hold_action_button(actions, "CORRER", Vector2(0, 0), Vector2(96, 50), "run")
	_add_hold_action_button(actions, "AGACHARSE", Vector2(102, 0), Vector2(96, 50), "crouch")
	_add_action_button(actions, "SALTAR", Vector2(0, 56), Vector2(96, 50), "jump")
	_add_action_button(actions, "ATACAR", Vector2(102, 56), Vector2(96, 50), "attack")
	_add_hold_action_button(actions, "MINAR", Vector2(0, 112), Vector2(96, 50), "mine")
	_add_action_button(actions, "PONER BLOQUES", Vector2(102, 112), Vector2(96, 50), "place")
	_add_hold_action_button(actions, "DEFENDER", Vector2(0, 168), Vector2(96, 50), "defend")
	_add_action_button(actions, "COMER", Vector2(102, 168), Vector2(96, 50), "eat")
	_add_action_button(actions, "TIPO", Vector2(0, 226), Vector2(46, 42), "cycle")
	_add_action_button(actions, "GUARDAR", Vector2(50, 226), Vector2(68, 42), "save")
	_add_action_button(actions, "ARMAD.", Vector2(122, 226), Vector2(76, 42), "armor")

	selected_label = Label.new()
	selected_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selected_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	selected_label.position = Vector2(0, 18)
	selected_label.size = Vector2(420, 34)
	selected_label.add_theme_color_override("font_color", Color.WHITE)
	selected_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	selected_label.add_theme_constant_override("shadow_offset_x", 2)
	selected_label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(selected_label)

	inventory_label = Label.new()
	inventory_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inventory_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	inventory_label.position = Vector2(0, 48)
	inventory_label.size = Vector2(420, 30)
	inventory_label.add_theme_color_override("font_color", Color.WHITE)
	inventory_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	inventory_label.add_theme_constant_override("shadow_offset_x", 2)
	inventory_label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(inventory_label)
	_update_inventory_hud()

	hunger_label = Label.new()
	hunger_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hunger_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hunger_label.position = Vector2(0, 76)
	hunger_label.size = Vector2(420, 26)
	hunger_label.add_theme_color_override("font_color", Color.WHITE)
	hunger_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	layer.add_child(hunger_label)
	_update_health_hud()

	recipe_label = Label.new()
	recipe_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	recipe_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	recipe_label.position = Vector2(0, -104)
	recipe_label.size = Vector2(420, 26)
	recipe_label.add_theme_color_override("font_color", Color.WHITE)
	recipe_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	layer.add_child(recipe_label)
	var recipe_buttons := Control.new()
	recipe_buttons.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	recipe_buttons.position = Vector2(0, -76)
	recipe_buttons.size = Vector2(420, 42)
	layer.add_child(recipe_buttons)
	recipe_buttons.size = Vector2(410, 42)
	_add_action_button(recipe_buttons, "COMERCIO", Vector2(0, 0), Vector2(78, 40), "trade")
	_add_action_button(recipe_buttons, "RECETA", Vector2(82, 0), Vector2(70, 40), "recipe")
	_add_action_button(recipe_buttons, "FABRICAR", Vector2(156, 0), Vector2(78, 40), "craft")
	_add_action_button(recipe_buttons, "PORTAL", Vector2(238, 0), Vector2(74, 40), "portal")
	_add_action_button(recipe_buttons, "ABRIR", Vector2(316, 0), Vector2(74, 40), "interact")
	_update_recipe_hud()

	var walk_hint := Label.new()
	walk_hint.text = "CAMINAR"
	walk_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	walk_hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	walk_hint.position = Vector2(30, -216) + joystick_offset
	walk_hint.size = Vector2(132, 24)
	walk_hint.add_theme_color_override("font_color", Color.WHITE)
	walk_hint.add_theme_color_override("font_shadow_color", Color.BLACK)
	walk_hint.add_theme_constant_override("shadow_offset_x", 2)
	walk_hint.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(walk_hint)
	var config_button := Button.new()
	config_button.text = "⚙"
	config_button.add_to_group("mobile_control_buttons")
	config_button.add_to_group("mobile_action_buttons")
	config_button.focus_mode = Control.FOCUS_NONE
	config_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	config_button.position = Vector2(-62, 16)
	config_button.size = Vector2(48, 44)
	layer.add_child(config_button)
	config_button.pressed.connect(_open_controls_settings)
	var inventory_button := Button.new()
	inventory_button.text = "MOCHILA"
	inventory_button.add_to_group("mobile_control_buttons")
	inventory_button.add_to_group("mobile_action_buttons")
	inventory_button.focus_mode = Control.FOCUS_NONE
	inventory_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	inventory_button.position = Vector2(-94, 66)
	inventory_button.size = Vector2(82, 42)
	layer.add_child(inventory_button)
	inventory_button.pressed.connect(_toggle_inventory)

	# Los botones de acción se crean al inicio del HUD para evitar bloqueos por otros elementos.

func _add_hold_button(parent: Control, label_text: String, pos: Vector2, button_size: Vector2, direction: String) -> void:
	var button := Button.new()
	button.text = label_text
	button.position = pos
	button.size = button_size
	button.focus_mode = Control.FOCUS_NONE
	button.modulate = Color(1, 1, 1, controls_opacity)
	button.add_to_group("mobile_control_buttons")
	parent.add_child(button)
	button.button_down.connect(func(): _set_mobile_direction(direction, true))
	button.button_up.connect(func(): _set_mobile_direction(direction, false))

func _add_hold_action_button(parent: Control, label_text: String, pos: Vector2, button_size: Vector2, action: String) -> void:
	var button := Button.new()
	button.text = label_text
	button.position = pos
	if button_layouts.has(action):
		button.position = button_layouts[action]
	button.size = button_size
	button.focus_mode = Control.FOCUS_NONE
	button.modulate = Color(1, 1, 1, controls_opacity)
	button.add_to_group("mobile_control_buttons")
	button.add_to_group("mobile_action_buttons")
	parent.add_child(button)
	button.gui_input.connect(func(event: InputEvent): _handle_button_layout_input(button, action, event))
	button.button_down.connect(func(): _set_mobile_hold(action, true))
	button.button_up.connect(func(): _set_mobile_hold(action, false))

func _set_mobile_hold(action: String, pressed: bool) -> void:
	if edit_controls_mode:
		return
	match action:
		"run": mobile_run = pressed
		"crouch": mobile_crouch = pressed
		"mine":
			mobile_mining = pressed
			if pressed:
				mobile_mining_timer = 0.0
		"defend": mobile_defend = pressed

func _add_action_button(parent: Control, label_text: String, pos: Vector2, button_size: Vector2, action: String) -> void:
	var button := Button.new()
	button.text = label_text
	button.position = pos
	if button_layouts.has(action):
		button.position = button_layouts[action]
	button.size = button_size
	button.focus_mode = Control.FOCUS_NONE
	button.modulate = Color(1, 1, 1, controls_opacity)
	button.add_to_group("mobile_control_buttons")
	button.add_to_group("mobile_action_buttons")
	parent.add_child(button)
	button.gui_input.connect(func(event: InputEvent): _handle_button_layout_input(button, action, event))
	button.pressed.connect(func(): _run_mobile_action(action))

func _create_virtual_joystick(layer: CanvasLayer) -> void:
	joystick_base = Panel.new()
	joystick_base.name = "VirtualJoystick"
	joystick_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick_base.position = Vector2(30, -190) + joystick_offset
	joystick_base.size = Vector2(132, 132) * joystick_scale
	joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base_style := StyleBoxFlat.new()
	base_style.bg_color = Color(0.12, 0.16, 0.20, controls_opacity * 0.72)
	base_style.corner_radius_top_left = 100
	base_style.corner_radius_top_right = 100
	base_style.corner_radius_bottom_left = 100
	base_style.corner_radius_bottom_right = 100
	base_style.border_width_left = 2
	base_style.border_width_top = 2
	base_style.border_width_right = 2
	base_style.border_width_bottom = 2
	base_style.border_color = Color(0.85, 0.9, 1, controls_opacity)
	joystick_base.add_theme_stylebox_override("panel", base_style)
	layer.add_child(joystick_base)
	joystick_knob = Panel.new()
	joystick_knob.size = Vector2(54, 54) * joystick_scale
	joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var knob_style := StyleBoxFlat.new()
	knob_style.bg_color = Color(0.72, 0.82, 0.94, controls_opacity)
	knob_style.corner_radius_top_left = 100
	knob_style.corner_radius_top_right = 100
	knob_style.corner_radius_bottom_left = 100
	knob_style.corner_radius_bottom_right = 100
	joystick_knob.add_theme_stylebox_override("panel", knob_style)
	joystick_base.add_child(joystick_knob)
	joystick_radius = 39.0 * joystick_scale

func _update_virtual_joystick(position: Vector2) -> void:
	var center := joystick_base.global_position + joystick_base.size * 0.5
	var offset := position - center
	if offset.length() > joystick_radius:
		offset = offset.normalized() * joystick_radius
	mobile_move = Vector2(offset.x, offset.y) / maxf(joystick_radius, 1.0)
	joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5 + offset

func _open_controls_settings() -> void:
	if controls_settings == null:
		controls_settings = AcceptDialog.new()
		controls_settings.title = "Personalizar controles"
		controls_settings.dialog_text = "Tamaño del joystick y transparencia de los botones."
		var panel := VBoxContainer.new()
		panel.custom_minimum_size = Vector2(280, 120)
		controls_settings.add_child(panel)
		var size_text := Label.new()
		size_text.text = "Tamaño del joystick"
		panel.add_child(size_text)
		var size_slider := HSlider.new()
		size_slider.min_value = 0.75
		size_slider.max_value = 1.4
		size_slider.step = 0.05
		size_slider.value = joystick_scale
		panel.add_child(size_slider)
		size_slider.value_changed.connect(_set_joystick_scale)
		var edit_toggle := CheckButton.new()
		edit_toggle.text = "Permitir mover botones individualmente"
		edit_toggle.button_pressed = edit_controls_mode
		panel.add_child(edit_toggle)
		edit_toggle.toggled.connect(_set_edit_controls_mode)
		var sensitivity_text := Label.new()
		sensitivity_text.text = "Sensibilidad de cámara"
		panel.add_child(sensitivity_text)
		var sensitivity_slider := HSlider.new()
		sensitivity_slider.min_value = 0.001
		sensitivity_slider.max_value = 0.006
		sensitivity_slider.step = 0.00025
		sensitivity_slider.value = mouse_sensitivity
		panel.add_child(sensitivity_slider)
		sensitivity_slider.value_changed.connect(_set_camera_sensitivity)
		var opacity_text := Label.new()
		opacity_text.text = "Transparencia de botones"
		panel.add_child(opacity_text)
		var x_text := Label.new()
		x_text.text = "Posición horizontal del joystick"
		panel.add_child(x_text)
		var x_slider := HSlider.new()
		x_slider.min_value = -100
		x_slider.max_value = 100
		x_slider.step = 5
		x_slider.value = joystick_offset.x
		panel.add_child(x_slider)
		x_slider.value_changed.connect(_set_joystick_x)
		var y_text := Label.new()
		y_text.text = "Posición vertical del joystick"
		panel.add_child(y_text)
		var y_slider := HSlider.new()
		y_slider.min_value = -100
		y_slider.max_value = 100
		y_slider.step = 5
		y_slider.value = joystick_offset.y
		panel.add_child(y_slider)
		y_slider.value_changed.connect(_set_joystick_y)
		var opacity_slider := HSlider.new()
		opacity_slider.min_value = 0.3
		opacity_slider.max_value = 1.0
		opacity_slider.step = 0.05
		opacity_slider.value = controls_opacity
		panel.add_child(opacity_slider)
		opacity_slider.value_changed.connect(_set_controls_opacity)
		add_child(controls_settings)
	controls_settings.popup_centered()

func _set_joystick_scale(value: float) -> void:
	joystick_scale = value
	if joystick_base != null:
		joystick_base.size = Vector2(132, 132) * value
		joystick_knob.size = Vector2(54, 54) * value
		joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5
		joystick_radius = 39.0 * value
	_save_controls_config()

func _set_joystick_x(value: float) -> void:
	joystick_offset.x = value
	if joystick_base != null:
		joystick_base.position.x = 30.0 + value
	_save_controls_config()

func _set_joystick_y(value: float) -> void:
	joystick_offset.y = value
	if joystick_base != null:
		joystick_base.position.y = -190.0 + value
	_save_controls_config()

func _set_camera_sensitivity(value: float) -> void:
	mouse_sensitivity = clampf(value, 0.001, 0.006)
	_save_controls_config()

func _set_controls_opacity(value: float) -> void:
	controls_opacity = value
	for control in get_tree().get_nodes_in_group("mobile_control_buttons"):
		control.modulate.a = value
	_save_controls_config()

func _save_controls_config() -> void:
	var config := ConfigFile.new()
	config.set_value("controls", "joystick_scale", joystick_scale)
	config.set_value("controls", "opacity", controls_opacity)
	config.set_value("controls", "joystick_x", joystick_offset.x)
	config.set_value("controls", "joystick_y", joystick_offset.y)
	config.set_value("controls", "camera_sensitivity", mouse_sensitivity)
	config.set_value("controls", "button_layouts", button_layouts)
	config.save(CONTROLS_CONFIG)

func _load_controls_config() -> void:
	var config := ConfigFile.new()
	if config.load(CONTROLS_CONFIG) == OK:
		joystick_scale = clampf(float(config.get_value("controls", "joystick_scale", 1.0)), 0.75, 1.4)
		controls_opacity = clampf(float(config.get_value("controls", "opacity", 0.88)), 0.3, 1.0)
		joystick_offset = Vector2(float(config.get_value("controls", "joystick_x", 0.0)), float(config.get_value("controls", "joystick_y", 0.0)))
		mouse_sensitivity = clampf(float(config.get_value("controls", "camera_sensitivity", mouse_sensitivity)), 0.001, 0.006)
		var saved_layouts: Variant = config.get_value("controls", "button_layouts", {})
		if saved_layouts is Dictionary:
			button_layouts = saved_layouts

func _apply_gamepad_deadzone(value: Vector2, deadzone: float = 0.18) -> Vector2:
	var strength := value.length()
	if strength <= deadzone:
		return Vector2.ZERO
	var scaled_strength := clampf((strength - deadzone) / (1.0 - deadzone), 0.0, 1.0)
	return value.normalized() * scaled_strength

func _trigger_strength(joy_id: int, axis: int) -> float:
	var raw := Input.get_joy_axis(joy_id, axis)
	# Algunos mandos informan -1 en reposo y otros 0; cubrimos ambos formatos.
	return maxf(raw, (raw + 1.0) * 0.5)

func _gamepad_trigger_pressed(joy_id: int, axis: int, trigger_button: JoyButton) -> bool:
	# Hay mandos Android/USB que exponen L2/R2 como botones y no como ejes.
	return _trigger_strength(joy_id, axis) > 0.58 or Input.is_joy_button_pressed(joy_id, trigger_button)

func _poll_gamepad(joy_id: int) -> void:
	var buttons := {"jump": JOY_BUTTON_A, "break": JOY_BUTTON_X, "place": JOY_BUTTON_B, "cycle": JOY_BUTTON_Y, "save": JOY_BUTTON_START, "attack": JOY_BUTTON_RIGHT_SHOULDER, "eat": JOY_BUTTON_LEFT_SHOULDER, "armor": JOY_BUTTON_DPAD_UP, "interact": JOY_BUTTON_RIGHT_STICK, "inventory": JOY_BUTTON_BACK, "trade": JOY_BUTTON_DPAD_RIGHT, "portal": JOY_BUTTON_DPAD_LEFT}
	for action_name in buttons:
		var down := Input.is_joy_button_pressed(joy_id, int(buttons[action_name]))
		if down and not bool(gamepad_buttons.get(action_name, false)):
			match action_name:
				"jump": mobile_jump = true
				"break": break_or_place_block(false)
				"place": break_or_place_block(true)
				"cycle": _select_next_block()
				"save": _save_game()
				"attack": attack_target()
				"eat": eat_food()
				"armor": equip_armor()
				"interact": interact_with_chest()
				"inventory": _toggle_inventory()
				"trade": trade_with_resident()
				"portal": use_portal()
		gamepad_buttons[action_name] = down
	gamepad_run = Input.is_joy_button_pressed(joy_id, JOY_BUTTON_LEFT_STICK)
	gamepad_crouch = Input.is_joy_button_pressed(joy_id, JOY_BUTTON_DPAD_DOWN)
	gamepad_defend = _gamepad_trigger_pressed(joy_id, JOY_AXIS_TRIGGER_LEFT, JOY_BUTTON_LEFT_TRIGGER)
	var mining_now := _gamepad_trigger_pressed(joy_id, JOY_AXIS_TRIGGER_RIGHT, JOY_BUTTON_RIGHT_TRIGGER)
	if mining_now and not gamepad_mining:
		mobile_mining_timer = 0.0
	gamepad_mining = mining_now

func _haptic_feedback(duration_ms: int) -> void:
	if _is_mobile_platform():
		Input.vibrate_handheld(duration_ms)
func _set_mobile_direction(direction: String, pressed: bool) -> void:
	match direction:
		"forward": mobile_move.y = -1.0 if pressed else 0.0
		"back": mobile_move.y = 1.0 if pressed else 0.0
		"left": mobile_move.x = -1.0 if pressed else 0.0
		"right": mobile_move.x = 1.0 if pressed else 0.0

func _set_edit_controls_mode(enabled: bool) -> void:
	edit_controls_mode = enabled
	active_button_drags.clear()
	if enabled:
		print("Edición de controles: arrastrá cada botón a la posición deseada.")
	else:
		_save_controls_config()
		print("Distribución de controles guardada.")

func _handle_button_layout_input(button: Button, action: String, event: InputEvent) -> void:
	if not edit_controls_mode:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			active_button_drags[event.index] = action
			button.modulate = Color(1.0, 0.85, 0.45, controls_opacity)
		else:
			if active_button_drags.get(event.index, "") == action:
				active_button_drags.erase(event.index)
				button.modulate = Color(1, 1, 1, controls_opacity)
				button_layouts[action] = button.position
				_save_controls_config()
	elif event is InputEventScreenDrag and active_button_drags.get(event.index, "") == action:
		button.position += event.relative
		button_layouts[action] = button.position

func _run_mobile_action(action: String) -> void:
	if edit_controls_mode:
		return
	match action:
		"jump": mobile_jump = true
		"break": break_or_place_block(false)
		"place": break_or_place_block(true)
		"cycle": _select_next_block()
		"save": _save_game()
		"recipe": _cycle_recipe()
		"craft": _craft_selected_recipe()
		"attack": attack_target()
		"eat": eat_food()
		"armor": equip_armor()
		"portal": use_portal()
		"interact": interact_with_chest()
		"inventory": _toggle_inventory()
		"trade": trade_with_resident()

func _select_next_block() -> void:
	var current_index := PLACEABLE_BLOCKS.find(selected_block_kind)
	selected_block_kind = PLACEABLE_BLOCKS[(current_index + 1) % PLACEABLE_BLOCKS.size()]
	_update_inventory_hud()

func _cycle_recipe() -> void:
	recipe_index = (recipe_index + 1) % RECIPES.size()
	_update_recipe_hud()

func _update_recipe_hud() -> void:
	if recipe_label == null:
		return
	var recipe: Dictionary = RECIPES[recipe_index]
	recipe_label.text = "Receta: " + str(recipe["name"]) + "  |  RECETA para cambiar"

func _craft_selected_recipe() -> void:
	var recipe: Dictionary = RECIPES[recipe_index]
	var needs: Dictionary = recipe["needs"]
	if recipe.get("station", "") == "furnace" and (inventory.size() <= 29 or inventory[29] <= 0):
		print("Necesitas fabricar un horno antes de fundir minerales")
		return
	for item_id in needs:
		if int(item_id) >= inventory.size() or inventory[int(item_id)] < int(needs[item_id]):
			print("Materiales insuficientes para: " + str(recipe["name"]))
			return
	for item_id in needs:
		inventory[int(item_id)] -= int(needs[item_id])
	var output_id := int(recipe["output"])
	inventory[output_id] += int(recipe["amount"])
	if _is_durable_item(output_id):
		item_durability[output_id] = _max_durability(output_id)
	_save_inventory()
	_update_inventory_hud()
	print("Fabricado: " + str(recipe["name"]))

func _update_inventory_hud() -> void:
	if selected_label != null:
		var dimension_name := str(world_node.call("get_dimension_name")) if world_node != null else "Mundo Principal"
		selected_label.text = "Dimensión: " + dimension_name + " | Bloque: " + BLOCK_NAMES[selected_block_kind]
	if inventory_label != null and inventory.size() >= BLOCK_NAMES.size():
		inventory_label.text = "Cantidad: " + str(inventory[selected_block_kind]) + "  |  TIPO: cambiar bloque"
	if inventory_panel != null and inventory_panel.visible:
		_refresh_inventory_panel()

func _toggle_inventory() -> void:
	if inventory_panel != null and inventory_panel.visible:
		_close_inventory()
		return
	if chest_panel != null and chest_panel.visible:
		_close_chest()
	_build_inventory_panel()
	inventory_panel.visible = true
	inventory_open = true
	_refresh_inventory_panel()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _build_inventory_panel() -> void:
	if inventory_panel != null:
		return
	var layer := get_node_or_null("MobileHUD") as CanvasLayer
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = "InventoryHUD"
		add_child(layer)
	inventory_panel = PanelContainer.new()
	inventory_panel.name = "PlayerInventoryPanel"
	inventory_panel.set_anchors_preset(Control.PRESET_CENTER)
	inventory_panel.position = Vector2(-172, -238)
	inventory_panel.custom_minimum_size = Vector2(344, 476)
	inventory_panel.size = Vector2(344, 476)
	inventory_panel.visible = false
	inventory_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(inventory_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	inventory_panel.add_child(column)
	var title := Label.new()
	title.text = "INVENTARIO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	inventory_status = Label.new()
	inventory_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(inventory_status)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(320, 350)
	column.add_child(scroll)
	inventory_grid = GridContainer.new()
	inventory_grid.columns = 3
	inventory_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(inventory_grid)
	var footer := HBoxContainer.new()
	column.add_child(footer)
	var equip_button := Button.new()
	equip_button.text = "EQUIPAR ARMADURA"
	equip_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equip_button.pressed.connect(func():
		equip_armor()
		_refresh_inventory_panel()
	)
	footer.add_child(equip_button)
	var remove_armor_button := Button.new()
	remove_armor_button.text = "QUITAR"
	remove_armor_button.pressed.connect(func():
		unequip_armor()
		_refresh_inventory_panel()
	)
	footer.add_child(remove_armor_button)
	var close_button := Button.new()
	close_button.text = "CERRAR"
	close_button.pressed.connect(_close_inventory)
	footer.add_child(close_button)

func _refresh_inventory_panel() -> void:
	if inventory_grid == null:
		return
	for child in inventory_grid.get_children():
		inventory_grid.remove_child(child)
		child.queue_free()
	for item_id in range(1, BLOCK_NAMES.size()):
		var amount := int(inventory[item_id]) if item_id < inventory.size() else 0
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(100, 58)
		slot.text = BLOCK_NAMES[item_id] + "\\n×" + str(amount)
		slot.add_theme_font_size_override("font_size", 12)
		slot.disabled = amount <= 0
		if item_id == selected_block_kind:
			slot.text = "✓ " + slot.text
		slot.pressed.connect(_select_inventory_item.bind(item_id))
		inventory_grid.add_child(slot)
	if inventory_status != null:
		inventory_status.text = "Vida %d/%d  ·  Armadura %d/15\nCasco: %s  Pechera: %s  Botas: %s" % [health, MAX_HEALTH, armor_points, _armor_item_name("head"), _armor_item_name("chest"), _armor_item_name("feet")]

func _select_inventory_item(item_id: int) -> void:
	if item_id < 0 or item_id >= inventory.size() or inventory[item_id] <= 0:
		return
	if PLACEABLE_BLOCKS.has(item_id):
		selected_block_kind = item_id
		_update_inventory_hud()
	else:
		if inventory_status != null:
			inventory_status.text = BLOCK_NAMES[item_id] + " · Usá EQUIPAR ARMADURA si corresponde."
	_refresh_inventory_panel()

func _close_inventory() -> void:
	if inventory_panel != null:
		inventory_panel.visible = false
	inventory_open = false
	if not _is_mobile_platform() and (chest_panel == null or not chest_panel.visible):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _load_inventory() -> void:
	var data: Variant = _read_inventory_file(INVENTORY_PATH)
	if data == null:
		data = _read_inventory_file(INVENTORY_PATH + ".bak")
	if data is Dictionary and data.get("items") is Array:
		var saved: Array = data["items"]
		for i in range(1, min(saved.size(), inventory.size())):
			inventory[i] = max(0, int(saved[i]))
		item_durability.clear()
		var saved_durability: Dictionary = data.get("durability", {})
		for key in saved_durability:
			item_durability[int(key)] = maxi(0, int(saved_durability[key]))
		var saved_armor: Dictionary = data.get("equipped_armor", {})
		for slot in ["head", "chest", "feet"]:
			equipped_armor[slot] = int(saved_armor.get(slot, 0))
		if saved_armor.is_empty():
			armor_points = maxi(0, int(data.get("armor_points", 0)))
		else:
			_recalculate_armor_points()

func _read_inventory_file(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var data: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not data is Dictionary or not data.get("items") is Array:
		return null
	return data

func _save_inventory() -> void:
	var temporary_path := INVENTORY_PATH + ".tmp"
	var backup_path := INVENTORY_PATH + ".bak"
	var payload := JSON.stringify({"version": 3, "items": inventory, "armor_points": armor_points, "equipped_armor": equipped_armor, "durability": item_durability})
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		push_warning("No se pudo abrir el guardado temporal del inventario: " + str(FileAccess.get_open_error()))
		return
	file.store_string(payload)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary_path))
		push_warning("Falló la escritura temporal del inventario.")
		return
	var target_absolute := ProjectSettings.globalize_path(INVENTORY_PATH)
	var temporary_absolute := ProjectSettings.globalize_path(temporary_path)
	var backup_absolute := ProjectSettings.globalize_path(backup_path)
	if FileAccess.file_exists(backup_path):
		DirAccess.remove_absolute(backup_absolute)
	if FileAccess.file_exists(INVENTORY_PATH):
		var backup_error := DirAccess.rename_absolute(target_absolute, backup_absolute)
		if backup_error != OK:
			DirAccess.remove_absolute(temporary_absolute)
			push_warning("No se pudo proteger el inventario anterior: " + str(backup_error))
			return
	var commit_error := DirAccess.rename_absolute(temporary_absolute, target_absolute)
	if commit_error != OK:
		if FileAccess.file_exists(backup_path):
			DirAccess.rename_absolute(backup_absolute, target_absolute)
		push_warning("No se pudo finalizar el guardado del inventario: " + str(commit_error))
		return
	if FileAccess.file_exists(backup_path):
		DirAccess.remove_absolute(backup_absolute)

func _save_game() -> void:
	if world_node != null:
		world_node.call("save_world")
	_save_inventory()
	_save_chest_storage()
	_save_player_state()
	print("Mundo, jugador, inventario y cofres guardados")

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
		if inventory_panel != null and inventory_panel.visible:
			_close_inventory()
		elif chest_panel != null and chest_panel.visible:
			_close_chest()
		else:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventKey and event.pressed and event.keycode == KEY_I:
		_toggle_inventory()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F5:
		_save_game()
	elif event is InputEventKey and event.pressed and event.keycode >= KEY_1 and event.keycode <= KEY_7:
		selected_block_kind = event.keycode - KEY_0
		_update_inventory_hud()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_R:
		_cycle_recipe()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_C:
		_craft_selected_recipe()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F:
		attack_target()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_E:
		eat_food()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_G:
		equip_armor()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_T:
		trade_with_resident()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_P:
		use_portal()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_H:
		if chest_panel != null and chest_panel.visible:
			_close_chest()
		else:
			interact_with_chest()
	elif event is InputEventScreenTouch:
		if event.pressed and joystick_base != null and joystick_base.get_global_rect().grow(24).has_point(event.position) and joystick_touch_id == -1:
			joystick_touch_id = event.index
			_update_virtual_joystick(event.position)
		elif event.pressed and touch_look_id == -1 and event.position.x > get_viewport().get_visible_rect().size.x * 0.42 and not _is_touch_over_action_button(event.position):
			touch_look_id = event.index
			last_touch_position = event.position
		elif not event.pressed:
			if event.index == joystick_touch_id:
				joystick_touch_id = -1
				mobile_move = Vector2.ZERO
				joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5
			if event.index == touch_look_id:
				touch_look_id = -1
	elif event is InputEventScreenDrag:
		if event.index == joystick_touch_id:
			_update_virtual_joystick(event.position)
		elif event.index == touch_look_id:
			var drag_event := event as InputEventScreenDrag
			var drag_delta: Vector2 = drag_event.position - last_touch_position
			last_touch_position = event.position
			_rotate_view(drag_delta)
func _is_touch_over_action_button(position: Vector2) -> bool:
	for control in get_tree().get_nodes_in_group("mobile_control_buttons"):
		if is_instance_valid(control) and control is Control and control.is_visible_in_tree() and control.get_global_rect().has_point(position):
			return true
	return false

func _rotate_view(delta: Vector2) -> void:
	rotate_y(-delta.x * mouse_sensitivity)
	head.rotate_x(-delta.y * mouse_sensitivity)
	head.rotation.x = clampf(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))

func _is_in_water() -> bool:
	if world_node == null:
		return false
	var feet := Vector3i(roundi(global_position.x), roundi(global_position.y + 0.35), roundi(global_position.z))
	var torso := Vector3i(roundi(global_position.x), roundi(global_position.y + 1.05), roundi(global_position.z))
	return int(world_node.call("get_block", feet)) == WATER_KIND or int(world_node.call("get_block", torso)) == WATER_KIND

func _physics_process(delta: float) -> void:
	damage_cooldown = maxf(0.0, damage_cooldown - delta)
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	var in_water := _is_in_water()
	var jump_pressed := Input.is_action_just_pressed("jump") or mobile_jump
	if in_water:
		velocity.y -= gravity * 0.18 * delta
		velocity.y = move_toward(velocity.y, 0.0, 1.6 * delta)
		if jump_pressed:
			velocity.y = jump_velocity * 0.68
	else:
		if not is_on_floor():
			velocity.y -= gravity * delta
		elif jump_pressed:
			velocity.y = jump_velocity
	mobile_jump = false

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if mobile_move.length() > 0.0:
		input_dir = mobile_move.limit_length(1.0)
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		var joy_id: int = pads[0]
		var left_stick := Vector2(Input.get_joy_axis(joy_id, JOY_AXIS_LEFT_X), Input.get_joy_axis(joy_id, JOY_AXIS_LEFT_Y))
		var left_input := _apply_gamepad_deadzone(left_stick)
		if left_input != Vector2.ZERO:
			input_dir = left_input
		var right_stick := Vector2(Input.get_joy_axis(joy_id, JOY_AXIS_RIGHT_X), Input.get_joy_axis(joy_id, JOY_AXIS_RIGHT_Y))
		var right_input := _apply_gamepad_deadzone(right_stick, 0.16)
		if right_input != Vector2.ZERO:
			_rotate_view(right_input * 12.0)
		_poll_gamepad(joy_id)
	else:
		gamepad_run = false
		gamepad_crouch = false
		gamepad_defend = false
		gamepad_mining = false
		gamepad_buttons.clear()
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var crouching := mobile_crouch or gamepad_crouch
	var running := mobile_run or gamepad_run
	var movement_multiplier := 0.45 if crouching else (1.65 if running else 1.0)
	var movement_speed := walk_speed * movement_multiplier * (0.62 if in_water else 1.0)
	if direction:
		velocity.x = direction.x * movement_speed
		velocity.z = direction.z * movement_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, movement_speed * 7.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, movement_speed * 7.0 * delta)
	move_and_slide()
	_check_dungeon_trap()

func _check_dungeon_trap() -> void:
	if world_node == null or damage_cooldown > 0.0:
		return
	var underfoot := Vector3i(roundi(global_position.x), roundi(global_position.y - 0.15), roundi(global_position.z))
	if int(world_node.call("get_block", underfoot)) == 71:
		print("¡Trampa de púas! Perdiste 4 puntos de vida.")
		take_damage(4)

func _unlock_secret_door(cell: Vector3i) -> void:
	if inventory.size() <= 70 or inventory[70] <= 0:
		print("La puerta está sellada. Necesitás una llave antigua.")
		return
	inventory[70] -= 1
	world_node.call("set_block", cell, 0)
	_save_inventory()
	_update_inventory_hud()
	print("¡Puerta secreta abierta!")
	_haptic_feedback(60)

func break_or_place_block(place: bool) -> void:
	var from := camera.global_position
	var to := from + -camera.global_transform.basis.z * reach
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	query.collision_mask = 1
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
		if not PLACEABLE_BLOCKS.has(selected_block_kind) or inventory[selected_block_kind] <= 0:
			print("No quedan bloques de " + BLOCK_NAMES[selected_block_kind])
			return
		if global_position.distance_to(Vector3(cell)) > reach or global_position.distance_to(Vector3(cell)) <= 1.35:
			return
		if not bool(world_node.call("can_place_block", cell, selected_block_kind)):
			print("No se puede construir ahí: el espacio está ocupado o fuera del mundo.")
			return
		var placement_orientation := 0
		if selected_block_kind >= 80 and selected_block_kind <= 83:
			placement_orientation = posmodi(int(round(camera.global_rotation.y / (PI * 0.5))), 4)
		world_node.call("set_block", cell, selected_block_kind, placement_orientation)
		_haptic_feedback(18)
		inventory[selected_block_kind] -= 1
		_save_inventory()
		_update_inventory_hud()
	else:
		var mined_kind := int(world_node.call("get_block", cell))
		if mined_kind == 83 or mined_kind == 84:
			_toggle_door(cell)
			mining_target = Vector3i(2147483647, 2147483647, 2147483647)
			mining_hits = 0
			return
		if mined_kind == 72:
			_unlock_secret_door(cell)
			mining_target = Vector3i(2147483647, 2147483647, 2147483647)
			mining_hits = 0
			return
		if mined_kind == 40:
			interact_with_chest()
			mining_target = Vector3i(2147483647, 2147483647, 2147483647)
			mining_hits = 0
			return
		if not PLACEABLE_BLOCKS.has(mined_kind) or mined_kind >= inventory.size():
			mining_target = Vector3i(2147483647, 2147483647, 2147483647)
			mining_hits = 0
			return
		if cell != mining_target:
			mining_target = cell
			mining_hits = 0
		var required_hits := _required_mining_hits(mined_kind)
		mining_hits += 1
		if mining_hits < required_hits:
			print("Extrayendo ", BLOCK_NAMES[mined_kind], ": ", mining_hits, "/", required_hits)
			_haptic_feedback(8)
			return
		world_node.call("set_block", cell, 0)
		mining_target = Vector3i(2147483647, 2147483647, 2147483647)
		mining_hits = 0
		_haptic_feedback(28)
		_consume_mining_tool(mined_kind)
		if mined_kind == 44:
			inventory[41] += 2
			print("Cosechaste 2 trigos.")
		else:
			inventory[mined_kind] += 1
		_save_inventory()
		_update_inventory_hud()


func use_portal() -> void:
	if world_node == null or not world_node.has_method("is_near_portal"):
		return
	if not bool(world_node.call("is_near_portal", global_position)):
		print("Acercate al portal dimensional para viajar.")
		return
	var current_dimension := int(world_node.call("get_dimension_id"))
	var next_dimension := (current_dimension + 1) % 4
	if bool(world_node.call("switch_dimension", next_dimension)):
		global_position = world_node.call("get_spawn_position")
		velocity = Vector3.ZERO
		mining_target = Vector3i(2147483647, 2147483647, 2147483647)
		mining_hits = 0
		_update_inventory_hud()
		print("Viajaste a: " + str(world_node.call("get_dimension_name")))
		_haptic_feedback(60)

func _chest_key(cell: Vector3i) -> String:
	return "%d,%d,%d" % [cell.x, cell.y, cell.z]

func _load_chest_storage() -> void:
	var data: Variant = _read_chest_storage_file(CHEST_SAVE_PATH)
	if data == null:
		data = _read_chest_storage_file(CHEST_SAVE_PATH + ".bak")
	if data is Dictionary and data.get("chests") is Dictionary:
		chest_loot = data["chests"]

func _read_chest_storage_file(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var data: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not data is Dictionary or int(data.get("version", 0)) != 1:
		return null
	if not data.get("chests") is Dictionary:
		return null
	return data

func _save_chest_storage() -> void:
	var temporary_path := CHEST_SAVE_PATH + ".tmp"
	var backup_path := CHEST_SAVE_PATH + ".bak"
	var payload := JSON.stringify({"version": 1, "chests": chest_loot})
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		push_warning("No se pudo abrir el guardado temporal de cofres: " + str(FileAccess.get_open_error()))
		return
	file.store_string(payload)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary_path))
		push_warning("Falló la escritura temporal del inventario de cofres.")
		return
	var target_absolute := ProjectSettings.globalize_path(CHEST_SAVE_PATH)
	var temporary_absolute := ProjectSettings.globalize_path(temporary_path)
	var backup_absolute := ProjectSettings.globalize_path(backup_path)
	if FileAccess.file_exists(backup_path):
		DirAccess.remove_absolute(backup_absolute)
	if FileAccess.file_exists(CHEST_SAVE_PATH):
		var backup_error := DirAccess.rename_absolute(target_absolute, backup_absolute)
		if backup_error != OK:
			DirAccess.remove_absolute(temporary_absolute)
			push_warning("No se pudo proteger el guardado anterior de cofres: " + str(backup_error))
			return
	var commit_error := DirAccess.rename_absolute(temporary_absolute, target_absolute)
	if commit_error != OK:
		if FileAccess.file_exists(backup_path):
			DirAccess.rename_absolute(backup_absolute, target_absolute)
		push_warning("No se pudo finalizar el guardado de cofres: " + str(commit_error))
		return
	if FileAccess.file_exists(backup_path):
		DirAccess.remove_absolute(backup_absolute)

func _toggle_door_at_ray() -> bool:
	if world_node == null:
		return false
	var from := camera.global_position
	var to := from + -camera.global_transform.basis.z * reach
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	var point: Vector3 = hit.position - hit.normal * 0.05
	var cell := Vector3i(roundi(point.x), roundi(point.y), roundi(point.z))
	var kind := int(world_node.call("get_block", cell))
	if kind != 83 and kind != 84:
		return false
	if global_position.distance_to(Vector3(cell)) > reach + 0.5:
		return false
	_toggle_door(cell)
	return true

func _toggle_door(cell: Vector3i) -> void:
	if world_node == null:
		return
	var kind := int(world_node.call("get_block", cell))
	var orientation := int(world_node.call("get_block_orientation", cell))
	if kind == 83:
		world_node.call("set_block", cell, 84, orientation)
		print("Puerta abierta.")
	elif kind == 84:
		world_node.call("set_block", cell, 83, orientation)
		print("Puerta cerrada.")
	_haptic_feedback(25)

func interact_with_chest() -> void:
	if _toggle_door_at_ray():
		return
	if world_node == null:
		return
	var from := camera.global_position
	var to := from + -camera.global_transform.basis.z * reach
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var point: Vector3 = hit.position - hit.normal * 0.05
	var cell := Vector3i(roundi(point.x), roundi(point.y), roundi(point.z))
	if int(world_node.call("get_block", cell)) != 40:
		print("Apunta a un cofre antiguo para abrirlo.")
		return
	if global_position.distance_to(Vector3(cell)) > reach + 0.5:
		return
	_open_chest(cell)

func _open_chest(cell: Vector3i) -> void:
	if inventory_panel != null and inventory_panel.visible:
		_close_inventory()
	current_chest_key = _chest_key(cell)
	if not chest_loot.has(current_chest_key):
		var possible_items := [24, 25, 26, 27, 28, 31, 32, 33, 42]
		var contents: Array = []
		for i in range(3):
			var item_id: int = possible_items[randi() % possible_items.size()]
			contents.append({"id": item_id, "amount": randi_range(1, 4)})
		if int(world_node.call("get_dimension_id")) == 0 and cell == Vector3i(0, -2, -15):
			contents.append({"id": 70, "amount": 1})
		chest_loot[current_chest_key] = contents
		_save_chest_storage()
	_build_chest_panel()
	chest_panel.visible = true
	_refresh_chest_rows()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _build_chest_panel() -> void:
	if chest_panel != null:
		return
	var layer := get_node_or_null("MobileHUD") as CanvasLayer
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = "ChestHUD"
		add_child(layer)
	chest_panel = PanelContainer.new()
	chest_panel.name = "AncientChestPanel"
	chest_panel.set_anchors_preset(Control.PRESET_CENTER)
	chest_panel.position = Vector2(-180, -155)
	chest_panel.size = Vector2(360, 310)
	chest_panel.custom_minimum_size = Vector2(360, 310)
	chest_panel.visible = false
	chest_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(chest_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	chest_panel.add_child(column)
	chest_title = Label.new()
	chest_title.text = "COFRE ANTIGUO"
	chest_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(chest_title)
	var hint := Label.new()
	hint.text = "Objetos encontrados"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	chest_rows = VBoxContainer.new()
	chest_rows.add_theme_constant_override("separation", 6)
	column.add_child(chest_rows)
	var close_button := Button.new()
	close_button.text = "CERRAR"
	close_button.pressed.connect(_close_chest)
	column.add_child(close_button)

func _refresh_chest_rows() -> void:
	if chest_rows == null:
		return
	for child in chest_rows.get_children():
		child.queue_free()
	var contents: Array = chest_loot.get(current_chest_key, [])
	if contents.is_empty():
		var empty_label := Label.new()
		empty_label.text = "Este cofre está vacío."
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chest_rows.add_child(empty_label)
		return
	for slot in range(contents.size()):
		var entry: Dictionary = contents[slot]
		var item_id := int(entry.get("id", 0))
		var amount := int(entry.get("amount", 0))
		var row := HBoxContainer.new()
		chest_rows.add_child(row)
		var item_label := Label.new()
		item_label.text = (BLOCK_NAMES[item_id] if item_id >= 0 and item_id < BLOCK_NAMES.size() else "Objeto") + " x" + str(amount)
		item_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(item_label)
		var take_button := Button.new()
		take_button.text = "TOMAR"
		take_button.pressed.connect(_take_chest_item.bind(slot))
		row.add_child(take_button)

func _take_chest_item(slot: int) -> void:
	var contents: Array = chest_loot.get(current_chest_key, [])
	if slot < 0 or slot >= contents.size():
		return
	var entry: Dictionary = contents[slot]
	add_item(int(entry.get("id", 0)), int(entry.get("amount", 0)))
	contents.remove_at(slot)
	chest_loot[current_chest_key] = contents
	_save_chest_storage()
	_refresh_chest_rows()
	_haptic_feedback(22)

func _close_chest() -> void:
	if chest_panel != null:
		chest_panel.visible = false
	current_chest_key = ""
	if not _is_mobile_platform():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _required_mining_hits(kind: int) -> int:
	var has_iron_pick := _item_is_usable(37)
	var has_stone_pick := _item_is_usable(21)
	var has_wood_pick := _item_is_usable(20)
	var has_stone_axe := _item_is_usable(23)
	var has_wood_axe := _item_is_usable(22)
	if (kind >= 24 and kind <= 28) or (kind >= 47 and kind <= 50) or (kind >= 55 and kind <= 59) or kind == 62 or kind == 63:
		if has_iron_pick:
			return 1
		if has_stone_pick:
			return 2
		if has_wood_pick:
			return 4
		return 8
	if kind == 3 or kind == 10 or kind == 52 or kind == 60 or kind == 61 or kind == 74 or kind == 76:
		if has_iron_pick:
			return 1
		if has_stone_pick:
			return 1
		if has_wood_pick:
			return 2
		return 4
	if kind == 4 or kind == 5 or kind == 75:
		if has_stone_axe or has_wood_axe:
			return 1
		return 3
	return 1 if has_stone_pick or has_wood_pick else 2

func add_item(item_id: int, amount: int) -> void:
	if item_id < 0 or item_id >= inventory.size() or amount <= 0:
		return
	inventory[item_id] += amount
	_save_inventory()
	_update_inventory_hud()

func _armor_value(item_id: int) -> int:
	match item_id:
		17: return 2
		18: return 4
		19: return 1
		34: return 3
		35: return 6
		36: return 2
	return 0

func _armor_item_name(slot: String) -> String:
	var item_id := int(equipped_armor.get(slot, 0))
	return BLOCK_NAMES[item_id] if item_id > 0 and item_id < BLOCK_NAMES.size() else "Vacío"

func _recalculate_armor_points() -> void:
	armor_points = 0
	for slot in ["head", "chest", "feet"]:
		armor_points += _armor_value(int(equipped_armor.get(slot, 0)))
	armor_points = mini(15, armor_points)

func equip_armor() -> void:
	var changed := false
	for slot in ["head", "chest", "feet"]:
		var current_id := int(equipped_armor.get(slot, 0))
		var candidates := [17, 34] if slot == "head" else ([18, 35] if slot == "chest" else [19, 36])
		var best_id := current_id
		for candidate in candidates:
			if inventory[candidate] > 0 and _armor_value(candidate) > _armor_value(best_id):
				best_id = candidate
		if best_id != current_id:
			if current_id > 0:
				inventory[current_id] += 1
			inventory[best_id] -= 1
			equipped_armor[slot] = best_id
			if not item_durability.has(best_id):
				item_durability[best_id] = _max_durability(best_id)
			changed = true
	if changed:
		_recalculate_armor_points()
		_save_inventory()
		_update_inventory_hud()
		_update_health_hud()
	else:
		print("No tenés una pieza mejor para equipar.")

func unequip_armor() -> void:
	var changed := false
	for slot in ["head", "chest", "feet"]:
		var item_id := int(equipped_armor.get(slot, 0))
		if item_id > 0:
			inventory[item_id] += 1
			equipped_armor[slot] = 0
			changed = true
	if changed:
		_recalculate_armor_points()
		_save_inventory()
		_update_inventory_hud()
		_update_health_hud()

func _is_durable_item(item_id: int) -> bool:
	return [14, 15, 17, 18, 19, 20, 21, 22, 23, 34, 35, 36, 37, 38, 39, 67, 68, 69].has(item_id)

func _max_durability(item_id: int) -> int:
	match item_id:
		14, 20, 22: return 60
		15, 21, 23: return 132
		17, 19: return 55
		18: return 80
		34, 36: return 165
		35: return 240
		37, 38, 39: return 251
		67: return 420
		68: return 380
		69: return 500
	return 1

func _item_is_usable(item_id: int) -> bool:
	if item_id < 0 or item_id >= inventory.size() or inventory[item_id] <= 0:
		return false
	if not _is_durable_item(item_id):
		return true
	if not item_durability.has(item_id):
		item_durability[item_id] = _max_durability(item_id)
	return int(item_durability[item_id]) > 0

func _damage_item(item_id: int, amount: int = 1) -> void:
	if not _is_durable_item(item_id):
		return
	if not item_durability.has(item_id):
		item_durability[item_id] = _max_durability(item_id)
	item_durability[item_id] = maxi(0, int(item_durability[item_id]) - amount)
	if int(item_durability[item_id]) <= 0:
		var was_equipped := false
		for slot in ["head", "chest", "feet"]:
			if int(equipped_armor.get(slot, 0)) == item_id:
				equipped_armor[slot] = 0
				was_equipped = true
		if was_equipped:
			_recalculate_armor_points()
		else:
			inventory[item_id] = maxi(0, inventory[item_id] - 1)
		print(BLOCK_NAMES[item_id] + " se rompió.")

func _damage_equipped_armor() -> void:
	for slot in ["head", "chest", "feet"]:
		var item_id := int(equipped_armor.get(slot, 0))
		if item_id > 0:
			_damage_item(item_id)

func _consume_attack_weapon() -> void:
	var weapon_id := _best_attack_weapon()
	if weapon_id > 0:
		_damage_item(weapon_id)
		_save_inventory()

func _consume_mining_tool(kind: int) -> void:
	var tool_id := 0
	if (kind >= 24 and kind <= 28) or (kind >= 47 and kind <= 50) or (kind >= 55 and kind <= 59) or kind == 62 or kind == 63 or kind == 3 or kind == 10 or kind == 52 or kind == 60 or kind == 61 or kind == 74 or kind == 76:
		for candidate in [37, 21, 20]:
			if _item_is_usable(candidate):
				tool_id = candidate
				break
	elif kind == 4 or kind == 5 or kind == 75:
		for candidate in [38, 23, 22]:
			if _item_is_usable(candidate):
				tool_id = candidate
				break
	if tool_id > 0:
		_damage_item(tool_id)
		_save_inventory()


func trade_with_resident() -> void:
	var nearest: Node3D = null
	var nearest_distance := 4.5
	for resident in get_tree().get_nodes_in_group("village_residents"):
		if not is_instance_valid(resident):
			continue
		var distance := global_position.distance_to(resident.global_position)
		if distance < nearest_distance:
			nearest = resident
			nearest_distance = distance
	if nearest == null:
		print("Acercate a un habitante para comerciar.")
		return
	if inventory.size() > 42 and inventory[41] >= 5:
		inventory[41] -= 5
		inventory[42] += 1
		print("Intercambio: 5 trigo por 1 esmeralda.")
	elif inventory.size() > 43 and inventory[42] >= 2:
		inventory[42] -= 2
		inventory[43] += 3
		print("Intercambio: 2 esmeraldas por 3 panes.")
	else:
		print("El habitante ofrece: 1 esmeralda por 5 trigos o 3 panes por 2 esmeraldas.")
		return
	_save_inventory()
	_update_inventory_hud()
	_haptic_feedback(35)

func eat_food() -> void:
	if hunger >= MAX_HUNGER and health >= MAX_HEALTH:
		return
	if inventory.size() > 43 and inventory[43] > 0:
		inventory[43] -= 1
		hunger = mini(MAX_HUNGER, hunger + 7)
		health = mini(MAX_HEALTH, health + 6)
	elif inventory.size() > 13 and inventory[13] > 0:
		inventory[13] -= 1
		hunger = mini(MAX_HUNGER, hunger + 4)
		health = mini(MAX_HEALTH, health + 3)
	else:
		return
	_save_inventory()
	_save_player_state()
	_update_inventory_hud()
	_update_health_hud()
	_haptic_feedback(18)

func _best_attack_weapon() -> int:
	for item_id in [69, 67, 68, 39, 15, 14]:
		if _item_is_usable(item_id):
			return item_id
	return 0

func _current_attack_damage() -> int:
	match _best_attack_weapon():
		69: return 18
		67: return 16
		68: return 15
		39: return 10
		15: return 8
		14: return 6
	return ATTACK_DAMAGE

func attack_target() -> void:
	if attack_cooldown > 0.0:
		return
	attack_cooldown = 0.48
	var from := camera.global_position
	var to := from + -camera.global_transform.basis.z * ATTACK_RANGE
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	query.collision_mask = 2
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var target: Object = hit.get("collider")
	if target != null and target.has_method("take_hit"):
		target.call("take_hit", _current_attack_damage())
		_consume_attack_weapon()
		_haptic_feedback(22)

func _update_health_hud() -> void:
	if health_label != null:
		health_label.text = "Vida: " + str(health) + "/" + str(MAX_HEALTH) + "  |  Armadura: " + str(armor_points)
	if hunger_label != null:
		hunger_label.text = "Hambre: " + str(hunger) + "/" + str(MAX_HUNGER)

func take_damage(amount: int) -> void:
	if damage_cooldown > 0.0 or health <= 0:
		return
	var armor_reduction := int(ceil(float(armor_points) * 0.18))
	var shield_reduction := int(ceil(float(amount) * 0.5)) if (mobile_defend or gamepad_defend) else 0
	var reduced_damage := maxi(1, amount - armor_reduction - shield_reduction)
	health = maxi(0, health - reduced_damage)
	_damage_equipped_armor()
	damage_cooldown = 1.0
	_update_health_hud()
	if health <= 0:
		print("Te derrotaron. Volvés a aparecer con vida completa.")
		global_position = world_node.call("get_spawn_position") if world_node != null else Vector3(0, 12, 0)
		velocity = Vector3.ZERO
		health = MAX_HEALTH
		_update_health_hud()
		_save_player_state()
