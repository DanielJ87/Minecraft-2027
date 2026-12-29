extends Node3D
class_name VoxelWaterSurface

var water_material := StandardMaterial3D.new()
var water_mesh: MeshInstance3D

func _ready() -> void:
	water_material.albedo_color = Color(0.12, 0.48, 0.78, 0.62)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	water_material.roughness = 0.18
	water_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	water_mesh = MeshInstance3D.new()
	water_mesh.name = "WaterMesh"
	water_mesh.material_override = water_material
	add_child(water_mesh)

func rebuild(blocks: Dictionary, water_kind: int) -> void:
	if water_mesh == null:
		return
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for cell in blocks:
		if int(blocks[cell]) != water_kind:
			continue
		var above := Vector3i(cell.x, cell.y + 1, cell.z)
		if blocks.has(above) and int(blocks[above]) == water_kind:
			continue
		var base := Vector3(cell.x, cell.y + 0.49, cell.z)
		var start := vertices.size()
		vertices.append(base + Vector3(-0.5, 0.0, -0.5))
		vertices.append(base + Vector3(-0.5, 0.0, 0.5))
		vertices.append(base + Vector3(0.5, 0.0, 0.5))
		vertices.append(base + Vector3(0.5, 0.0, -0.5))
		for i in range(4):
			normals.append(Vector3.UP)
		indices.append_array(PackedInt32Array([start, start + 1, start + 2, start, start + 2, start + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	if vertices.size() > 0:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	water_mesh.mesh = mesh
