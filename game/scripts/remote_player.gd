extends Node3D
class_name RemoteVoxelPlayer

var target_position := Vector3.ZERO
var target_yaw := 0.0
var target_pitch := 0.0
var _skin_material: StandardMaterial3D
var _outfit_material: StandardMaterial3D
var _head: MeshInstance3D
var _hair: MeshInstance3D
var _body: MeshInstance3D

func _ready() -> void:
	_outfit_material = StandardMaterial3D.new()
	_outfit_material.roughness = 0.95
	_skin_material = StandardMaterial3D.new()
	_skin_material.roughness = 0.95
	_body = _add_box("Body", Vector3(0.0, 1.02, 0.0), Vector3(0.62, 0.78, 0.30), _outfit_material)
	_head = _add_box("Head", Vector3(0.0, 1.68, 0.0), Vector3(0.48, 0.48, 0.48), _skin_material)
	_hair = _add_box("Hair", Vector3(0.0, 1.94, 0.0), Vector3(0.50, 0.12, 0.50), StandardMaterial3D.new())
	_add_box("LeftArm", Vector3(-0.40, 1.02, 0.0), Vector3(0.22, 0.72, 0.28), _outfit_material)
	_add_box("RightArm", Vector3(0.40, 1.02, 0.0), Vector3(0.22, 0.72, 0.28), _outfit_material)
	_add_box("LeftLeg", Vector3(-0.17, 0.43, 0.0), Vector3(0.27, 0.52, 0.29), _outfit_material)
	_add_box("RightLeg", Vector3(0.17, 0.43, 0.0), Vector3(0.27, 0.52, 0.29), _outfit_material)
	set_appearance("Media", "Corto", "Azul")

func _add_box(node_name: String, local_position: Vector3, dimensions: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	part.mesh = mesh
	part.position = local_position
	part.material_override = material
	add_child(part)
	return part

func set_appearance(skin: String, hair: String, outfit: String) -> void:
	var skin_colors := {"Clara": Color(0.96, 0.78, 0.64), "Media": Color(0.78, 0.57, 0.40), "Morena": Color(0.52, 0.32, 0.21), "Oscura": Color(0.30, 0.19, 0.14)}
	var outfit_colors := {"Azul": Color(0.12, 0.34, 0.82), "Verde": Color(0.16, 0.55, 0.24), "Rojo": Color(0.78, 0.14, 0.12), "Negro": Color(0.12, 0.13, 0.16), "Violeta": Color(0.48, 0.20, 0.68)}
	var skin_tone := "Media"
	if skin == "Herobrine":
		skin_tone = "Clara"
	_skin_material.albedo_color = skin_colors.get(skin_tone, skin_colors["Media"])
	_outfit_material.albedo_color = outfit_colors.get("Azul" if skin in ["Steve", "Herobrine"] else outfit, outfit_colors["Azul"])
	if skin == "Herobrine":
		var eyes_material := StandardMaterial3D.new()
		eyes_material.albedo_color = Color(0.95, 0.98, 1.0)
		if get_node_or_null("LeftEye") == null:
			_add_box("LeftEye", Vector3(-0.105, 1.70, -0.246), Vector3(0.075, 0.055, 0.018), eyes_material)
			_add_box("RightEye", Vector3(0.105, 1.70, -0.246), Vector3(0.075, 0.055, 0.018), eyes_material)
	else:
		for eye_name in ["LeftEye", "RightEye"]:
			var eye := get_node_or_null(eye_name)
			if eye != null:
				eye.queue_free()
	var hair_material := _hair.material_override as StandardMaterial3D
	hair_material.albedo_color = Color(0.16, 0.10, 0.07)
	_hair.visible = hair != "Rapado"
	if hair == "Largo":
		_hair.position.y = 1.76
		_hair.scale = Vector3(1.0, 2.1, 1.0)
	elif hair == "Rizado":
		_hair.position.y = 1.96
		_hair.scale = Vector3(1.12, 1.25, 1.12)
	else:
		_hair.position.y = 1.94
		_hair.scale = Vector3.ONE

func set_network_state(world_position: Vector3, yaw: float, pitch: float) -> void:
	target_position = world_position
	target_yaw = yaw
	target_pitch = pitch
	if _head != null:
		_head.rotation.x = pitch

func _process(delta: float) -> void:
	var weight := clampf(delta * 12.0, 0.0, 1.0)
	global_position = global_position.lerp(target_position, weight)
	rotation.y = lerp_angle(rotation.y, target_yaw, weight)
