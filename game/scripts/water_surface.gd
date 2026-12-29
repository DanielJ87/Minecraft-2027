extends Node3D
class_name VoxelWaterSurface

var water_material := ShaderMaterial.new()
var water_mesh: MeshInstance3D

func _ready() -> void:
	var water_shader := Shader.new()
	water_shader.code = "shader_type spatial;\nrender_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;\nuniform vec4 water_color : source_color = vec4(0.12, 0.48, 0.78, 0.62);\nvoid vertex() {\n float wave = sin((VERTEX.x + TIME * 1.2) * 2.4) * 0.025 + cos((VERTEX.z - TIME * 0.8) * 2.0) * 0.02;\n VERTEX.y += wave;\n}\nvoid fragment() {\n ALBEDO = water_color.rgb;\n ALPHA = water_color.a;\n ROUGHNESS = 0.18;\n METALLIC = 0.05;\n}\n"
	water_material.shader = water_shader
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
