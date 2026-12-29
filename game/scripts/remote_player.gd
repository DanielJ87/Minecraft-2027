extends Node3D
class_name RemoteVoxelPlayer

var target_position := Vector3.ZERO
var target_yaw := 0.0
var target_pitch := 0.0

func _ready() -> void:
	var body := MeshInstance3D.new()
	body.name = "Body"
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.34
	body_mesh.height = 1.25
	body.mesh = body_mesh
	body.position.y = 0.82
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = Color.from_hsv(float(get_instance_id() % 997) / 997.0, 0.58, 0.88)
	body_material.roughness = 0.9
	body.material_override = body_material
	add_child(body)

	var head := MeshInstance3D.new()
	head.name = "Head"
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.25
	head_mesh.height = 0.5
	head.mesh = head_mesh
	head.position.y = 1.62
	var head_material := StandardMaterial3D.new()
	head_material.albedo_color = Color(0.82, 0.68, 0.52)
	head_material.roughness = 0.95
	head.material_override = head_material
	add_child(head)

func set_network_state(world_position: Vector3, yaw: float, pitch: float) -> void:
	target_position = world_position
	target_yaw = yaw
	target_pitch = pitch

func _process(delta: float) -> void:
	global_position = global_position.lerp(target_position, clampf(delta * 12.0, 0.0, 1.0))
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 12.0, 0.0, 1.0))
