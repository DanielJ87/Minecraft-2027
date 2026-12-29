extends Node3D
class_name VoxelWorld

const WORLD_RADIUS := 24
const MIN_Y := -4
const MAX_Y := 18
const SAVE_PATH := "user://world_2027.json"

var blocks: Dictionary = {}
var terrain_body: StaticBody3D
var terrain_mesh: MeshInstance3D
var terrain_material := StandardMaterial3D.new()

# Cada cara: normal, cuatro vértices locales y color base.
const FACES := [
	[Vector3i(1,0,0), [Vector3(0.5,-0.5,-0.5),Vector3(0.5,0.5,-0.5),Vector3(0.5,0.5,0.5),Vector3(0.5,-0.5,0.5)]],
	[Vector3i(-1,0,0), [Vector3(-0.5,-0.5,0.5),Vector3(-0.5,0.5,0.5),Vector3(-0.5,0.5,-0.5),Vector3(-0.5,-0.5,-0.5)]],
	[Vector3i(0,1,0), [Vector3(-0.5,0.5,-0.5),Vector3(-0.5,0.5,0.5),Vector3(0.5,0.5,0.5),Vector3(0.5,0.5,-0.5)]],
	[Vector3i(0,-1,0), [Vector3(-0.5,-0.5,0.5),Vector3(-0.5,-0.5,-0.5),Vector3(0.5,-0.5,-0.5),Vector3(0.5,-0.5,0.5)]],
	[Vector3i(0,0,1), [Vector3(0.5,-0.5,0.5),Vector3(0.5,0.5,0.5),Vector3(-0.5,0.5,0.5),Vector3(-0.5,-0.5,0.5)]],
	[Vector3i(0,0,-1), [Vector3(-0.5,-0.5,-0.5),Vector3(-0.5,0.5,-0.5),Vector3(0.5,0.5,-0.5),Vector3(0.5,-0.5,-0.5)]]
]

func _ready() -> void:
	terrain_material.vertex_color_use_as_albedo = true
	terrain_material.roughness = 1.0
	_create_terrain_nodes()
	if not load_world():
		_build_initial_world()
		_rebuild_mesh()

func _height_at(x: int, z: int) -> int:
	var broad := sin(float(x) * 0.11) * 2.2 + cos(float(z) * 0.13) * 2.0
	var detail := sin(float(x + z) * 0.31) * 0.8
	return int(round(2.0 + broad + detail))

func _build_initial_world() -> void:
	for x in range(-WORLD_RADIUS, WORLD_RADIUS):
		for z in range(-WORLD_RADIUS, WORLD_RADIUS):
			var height := _height_at(x, z)
			for y in range(MIN_Y, height + 1):
				var kind := 1
				if y == height:
					kind = 1 # césped
				elif y >= height - 3:
					kind = 2 # tierra
				else:
					kind = 3 # piedra
				blocks[Vector3i(x, y, z)] = kind

func _create_terrain_nodes() -> void:
	terrain_body = StaticBody3D.new()
	terrain_body.name = "GeneratedTerrain"
	add_child(terrain_body)
	terrain_mesh = MeshInstance3D.new()
	terrain_mesh.name = "TerrainMesh"
	terrain_mesh.material_override = terrain_material
	terrain_body.add_child(terrain_mesh)

func _color_for(kind: int, face_index: int) -> Color:
	var base := Color(0.30, 0.66, 0.22)
	if kind == 2:
		base = Color(0.42, 0.25, 0.13)
	elif kind == 3:
		base = Color(0.48, 0.50, 0.52)
	elif kind == 4:
		base = Color(0.48, 0.30, 0.16)
	elif kind == 5:
		base = Color(0.20, 0.48, 0.19)
	if face_index == 2:
		return base
	if face_index == 3:
		return base.darkened(0.35)
	return base.darkened(0.16)

func _rebuild_mesh() -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for cell in blocks:
		var kind: int = blocks[cell]
		for face_index in range(FACES.size()):
			var face: Array = FACES[face_index]
			var normal: Vector3i = face[0]
			if blocks.has(cell + normal):
				continue
			var corners: Array = face[1]
			var start := vertices.size()
			for corner in corners:
				vertices.append(Vector3(cell) + corner)
				normals.append(Vector3(normal))
				colors.append(_color_for(kind, face_index))
			indices.append_array(PackedInt32Array([start, start+1, start+2, start, start+2, start+3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	terrain_mesh.mesh = mesh
	for child in terrain_body.get_children():
		if child is CollisionShape3D:
			child.queue_free()
	var collision := CollisionShape3D.new()
	collision.shape = mesh.create_trimesh_shape()
	terrain_body.add_child(collision)

func set_block(cell: Vector3i, kind: int) -> void:
	if cell.y < MIN_Y or cell.y > MAX_Y:
		return
	if kind <= 0:
		blocks.erase(cell)
	else:
		blocks[cell] = kind
	_rebuild_mesh()

func save_world() -> bool:
	var entries: Array = []
	for cell in blocks:
		entries.append([cell.x, cell.y, cell.z, blocks[cell]])
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"version": 1, "blocks": entries}))
	return true

func load_world() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary or not parsed.has("blocks"):
		return false
	blocks.clear()
	for entry in parsed["blocks"]:
		if entry is Array and entry.size() == 4:
			blocks[Vector3i(int(entry[0]), int(entry[1]), int(entry[2]))] = int(entry[3])
	_rebuild_mesh()
	return true
