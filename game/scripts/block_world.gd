extends Node3D
class_name VoxelWorld

const WORLD_RADIUS := 24
const MIN_Y := -4
const MAX_Y := 18
const WATER_LEVEL := 2
const WATER_KIND := 8
const LEGACY_SAVE_PATH := "user://world_2027.json"
var dimension_id := 0
var portal_position := Vector3.ZERO

var blocks: Dictionary = {}
var block_rotations: Dictionary = {}
var terrain_body: StaticBody3D
var terrain_mesh: MeshInstance3D
var water_surface: Node3D
var mesh_rebuild_timer: Timer
var terrain_material := StandardMaterial3D.new()
var glass_material := StandardMaterial3D.new()
var glass_mesh_instance: MeshInstance3D
var open_door_mesh_instance: MeshInstance3D
var cave_noise := FastNoiseLite.new()
var creature_scene_script: Script
var village_centers: Array[Vector3i] = []
var crop_growth_timer := 0.0
var autosave_timer := 0.0
var world_dirty := true
const AUTOSAVE_INTERVAL := 60.0
var dungeon_generation_applied := false
var _snapshot_started := false

const FACES := [
	[Vector3i(1,0,0), [Vector3(0.5,-0.5,-0.5),Vector3(0.5,0.5,-0.5),Vector3(0.5,0.5,0.5),Vector3(0.5,-0.5,0.5)]],
	[Vector3i(-1,0,0), [Vector3(-0.5,-0.5,0.5),Vector3(-0.5,0.5,0.5),Vector3(-0.5,0.5,-0.5),Vector3(-0.5,-0.5,-0.5)]],
	[Vector3i(0,1,0), [Vector3(-0.5,0.5,-0.5),Vector3(-0.5,0.5,0.5),Vector3(0.5,0.5,0.5),Vector3(0.5,0.5,-0.5)]],
	[Vector3i(0,-1,0), [Vector3(-0.5,-0.5,0.5),Vector3(-0.5,-0.5,-0.5),Vector3(0.5,-0.5,-0.5),Vector3(0.5,-0.5,0.5)]],
	[Vector3i(0,0,1), [Vector3(0.5,-0.5,0.5),Vector3(0.5,0.5,0.5),Vector3(-0.5,0.5,0.5),Vector3(-0.5,-0.5,0.5)]],
	[Vector3i(0,0,-1), [Vector3(-0.5,-0.5,-0.5),Vector3(-0.5,0.5,-0.5),Vector3(0.5,0.5,-0.5),Vector3(0.5,-0.5,-0.5)]]
]

func _ready() -> void:
	cave_noise.seed = 2027
	cave_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	cave_noise.frequency = 0.075
	terrain_material.vertex_color_use_as_albedo = true
	terrain_material.roughness = 1.0
	glass_material.vertex_color_use_as_albedo = true
	glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_material.albedo_color = Color(1.0, 1.0, 1.0, 0.38)
	glass_material.roughness = 0.12
	glass_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_create_terrain_nodes()
	var network_client := multiplayer.multiplayer_peer != null and not multiplayer.is_server()
	if network_client:
		# El cliente no debe cargar ni generar su mundo local: espera la copia autoritativa.
		blocks.clear()
		world_dirty = false
		rpc_id(1, "request_world_snapshot")
	else:
		if not load_world():
			_build_initial_world()
			_build_dimension_fortress()
			_rebuild_mesh()
		_build_dimension_portal()
		_rebuild_mesh()
		_spawn_creatures()
		_spawn_hostile_creatures()
		_spawn_dimension_guardian()
		if dimension_id == 0:
			_spawn_village_residents()
			_spawn_farm_animals()
		if multiplayer.multiplayer_peer != null and multiplayer.is_server():
			if not multiplayer.peer_connected.is_connected(_on_network_peer_connected):
				multiplayer.peer_connected.connect(_on_network_peer_connected)



func _process(delta: float) -> void:
	crop_growth_timer += delta
	if crop_growth_timer >= 25.0:
		crop_growth_timer = 0.0
		if multiplayer.multiplayer_peer == null or multiplayer.is_server():
			_regrow_village_crops()
	autosave_timer += delta
	if autosave_timer >= AUTOSAVE_INTERVAL:
		autosave_timer = 0.0
		# Los clientes nunca guardan la copia compartida sobre su mundo individual.
		if (multiplayer.multiplayer_peer == null or multiplayer.is_server()) and world_dirty and not save_world():
			push_warning("No se pudo completar el guardado automático del mundo.")

func _exit_tree() -> void:
	if not blocks.is_empty() and (multiplayer.multiplayer_peer == null or multiplayer.is_server()):
		save_world()

func _regrow_village_crops() -> void:
	var changed := false
	for cell in blocks.keys():
		if int(blocks[cell]) == 45:
			var crop_cell: Vector3i = cell + Vector3i.UP
			if not blocks.has(crop_cell):
				blocks[crop_cell] = 44
				changed = true
	if changed:
		world_dirty = true
		_rebuild_mesh()

func _spawn_farm_animals() -> void:
	var animal_script: Script = load("res://scripts/farm_animal.gd")
	if animal_script == null:
		push_warning("No se pudo cargar el sistema de animales de granja.")
		return
	var animal_number := 0
	for center in village_centers:
		for species in range(3):
			var animal := CharacterBody3D.new()
			animal.set_script(animal_script)
			animal.name = "FarmAnimal_%02d" % animal_number
			animal.set("species", species)
			animal.position = Vector3(center.x + 6.0 + species * 1.3, center.y + 1.0, center.z + 8.0)
			animal.set("home_position", animal.position)
			add_child(animal)
			animal_number += 1


func _spawn_creatures() -> void:
	var creature_script: Script = load("res://scripts/creature.gd")
	if creature_script == null:
		push_warning("No se pudo cargar el sistema de criaturas.")
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 20271229
	var spawned := 0
	var attempts := 0
	while spawned < 8 and attempts < 80:
		attempts += 1
		var x := rng.randi_range(-WORLD_RADIUS + 4, WORLD_RADIUS - 4)
		var z := rng.randi_range(-WORLD_RADIUS + 4, WORLD_RADIUS - 4)
		if Vector2(x, z).length() < 7.0:
			continue
		var biome := _biome_at(x, z)
		var ground_y := _height_at(x, z)
		if dimension_id == 0 and (biome == 2 or ground_y < WATER_LEVEL):
			continue
		if dimension_id == 2 and not _is_sky_island(x, z):
			continue
		if dimension_id == 3 and ground_y < MIN_Y + 2:
			continue
		var creature := CharacterBody3D.new()
		creature.set_script(creature_script)
		creature.name = "Creature_%02d" % spawned
		creature.position = Vector3(x, ground_y + 1.05, z)
		if biome == 1:
			creature.set("body_color", Color(0.72, 0.57, 0.32))
			creature.set("move_speed", 1.35)
		else:
			creature.set("body_color", Color(0.42, 0.62, 0.30))
			creature.set("move_speed", 1.1)
		add_child(creature)
		spawned += 1


func _spawn_hostile_creatures() -> void:
	var creature_script: Script = load("res://scripts/creature.gd")
	if creature_script == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 20271230
	var spawned := 0
	var attempts := 0
	while spawned < 2 and attempts < 60:
		attempts += 1
		var x := rng.randi_range(-WORLD_RADIUS + 5, WORLD_RADIUS - 5)
		var z := rng.randi_range(-WORLD_RADIUS + 5, WORLD_RADIUS - 5)
		if Vector2(x, z).length() < 12.0:
			continue
		var biome := _biome_at(x, z)
		var ground_y := _height_at(x, z)
		if dimension_id == 0 and (biome == 2 or ground_y < WATER_LEVEL):
			continue
		if dimension_id == 2 and not _is_sky_island(x, z):
			continue
		if dimension_id == 3 and ground_y < MIN_Y + 2:
			continue
		var enemy := CharacterBody3D.new()
		enemy.set_script(creature_script)
		enemy.name = "Hostile_%02d_Dimension_%d" % [spawned, dimension_id]
		enemy.set("hostile", true)
		enemy.set("dimension_id", dimension_id)
		enemy.set("body_color", Color(0.30, 0.16, 0.19))
		enemy.set("move_speed", 1.45)
		enemy.position = Vector3(x, ground_y + 1.05, z)
		add_child(enemy)
		spawned += 1

func _spawn_dimension_guardian() -> void:
	if dimension_id == 0:
		return
	var creature_script: Script = load("res://scripts/creature.gd")
	if creature_script == null:
		return
	var guardian := CharacterBody3D.new()
	guardian.set_script(creature_script)
	guardian.name = "Guardian_Dimension_%d" % dimension_id
	guardian.set("hostile", true)
	guardian.set("boss", true)
	guardian.set("dimension_id", dimension_id)
	match dimension_id:
		1:
			guardian.set("boss_name", "Coloso de Ceniza")
			guardian.set("body_color", Color(0.65, 0.19, 0.08))
			guardian.set("move_speed", 1.25)
		2:
			guardian.set("boss_name", "Guardián Celeste")
			guardian.set("body_color", Color(0.18, 0.68, 0.82))
			guardian.set("move_speed", 1.55)
		3:
			guardian.set("boss_name", "Devorador del Abismo")
			guardian.set("body_color", Color(0.34, 0.10, 0.52))
			guardian.set("move_speed", 1.10)
	var boss_x := 16
	var boss_z := 16
	guardian.position = Vector3(boss_x, _height_at(boss_x, boss_z) + 1.2, boss_z)
	add_child(guardian)


func _biome_at(x: int, z: int) -> int:
	var climate := sin(float(x) * 0.035) + cos(float(z) * 0.041) + sin(float(x - z) * 0.021) * 0.6
	if dimension_id == 1:
		return 1
	if dimension_id == 2:
		return 0
	if dimension_id == 3:
		return 2
	if climate > 0.72:
		return 1
	if climate < -0.78:
		return 2
	return 0

func _height_at(x: int, z: int) -> int:
	if dimension_id == 1:
		return int(round(3.0 + sin(float(x) * 0.16) * 2.5 + cos(float(z) * 0.12) * 2.0))
	if dimension_id == 2:
		return int(round(11.0 + sin(float(x) * 0.20) * 2.0 + cos(float(z) * 0.17) * 2.0))
	if dimension_id == 3:
		return int(round(-1.0 + sin(float(x) * 0.18) * 1.8 + cos(float(z) * 0.15) * 1.5))
	var broad := sin(float(x) * 0.11) * 2.2 + cos(float(z) * 0.13) * 2.0
	var detail := sin(float(x + z) * 0.31) * 0.8
	var biome := _biome_at(x, z)
	if biome == 1:
		broad *= 0.62
	elif biome == 2:
		broad *= 1.25
	return int(round(2.0 + broad + detail))

func _is_sky_island(x: int, z: int) -> bool:
	for center in [Vector2i(0, 0), Vector2i(-15, -10), Vector2i(15, 11), Vector2i(-12, 15)]:
		if Vector2(x - center.x, z - center.y).length() <= (8.0 if center == Vector2i(0, 0) else 6.0):
			return true
	return false

func _build_initial_world() -> void:
	for x in range(-WORLD_RADIUS, WORLD_RADIUS):
		for z in range(-WORLD_RADIUS, WORLD_RADIUS):
			if dimension_id == 2 and not _is_sky_island(x, z):
				continue
			var height := _height_at(x, z)
			var biome := _biome_at(x, z)
			var base_y := 6 if dimension_id == 2 else MIN_Y
			for y in range(base_y, height + 1):
				var kind := 3
				if y == height:
					kind = 51 if dimension_id == 1 else (52 if dimension_id == 2 else (60 if dimension_id == 3 else (6 if biome == 1 else (7 if biome == 2 else 1))))
				elif y >= height - 3:
					kind = 3 if dimension_id != 2 and dimension_id != 3 else (52 if dimension_id == 2 else 61)

				blocks[Vector3i(x, y, z)] = kind
			if biome == 0 and abs(x) > 3 and abs(z) > 3 and _tree_roll(x, z) > 0.965:
				_add_tree(x, height + 1, z)
	var carved: Array[Vector3i] = []
	for cell in blocks:
		var surface := _height_at(cell.x, cell.z)
		if dimension_id != 2 and cell.y < surface - 2 and cell.y > MIN_Y + 1 and cave_noise.get_noise_3d(float(cell.x), float(cell.y), float(cell.z)) > 0.43:
			carved.append(cell)
	for cell in carved:
		blocks.erase(cell)
	for cell: Vector3i in blocks.keys():
		var surface_height: int = _height_at(cell.x, cell.z)
		var base_kind := int(blocks[cell])
		var is_mineable_rock := base_kind == 3 or (dimension_id == 2 and base_kind == 52) or (dimension_id == 3 and base_kind == 61)
		if not is_mineable_rock or cell.y >= surface_height - 2:
			continue
		var ore_roll: float = abs(sin(float(cell.x * 127 + cell.y * 53 + cell.z * 311) * 0.173) * cos(float(cell.x * 29 - cell.y * 97 + cell.z * 71) * 0.119))
		if dimension_id == 1 and cell.y < surface_height - 3 and ore_roll > 0.9975:
			blocks[cell] = 55
		elif dimension_id == 2 and ore_roll > 0.9975:
			blocks[cell] = 56
		elif dimension_id == 3 and ore_roll > 0.997:
			blocks[cell] = 63
		elif dimension_id == 3 and ore_roll > 0.991:
			blocks[cell] = 62
		elif dimension_id == 0 and cell.y < surface_height - 12 and ore_roll > 0.9996:
			blocks[cell] = 59
		elif dimension_id == 0 and cell.y < surface_height - 5 and ore_roll > 0.989:
			blocks[cell] = 57
		elif dimension_id == 0 and cell.y < surface_height - 8 and ore_roll > 0.995:
			blocks[cell] = 58
		elif cell.y < surface_height - 10 and ore_roll > 0.9994:
			blocks[cell] = 47
		elif cell.y < surface_height - 9 and ore_roll > 0.9992:
			blocks[cell] = 48
		elif cell.y < surface_height - 7 and ore_roll > 0.9990:
			blocks[cell] = 49
		elif cell.y < surface_height - 6 and ore_roll > 0.9988:
			blocks[cell] = 50
		elif cell.y < surface_height - 10 and ore_roll > 0.9985:
			blocks[cell] = 28
		elif cell.y < surface_height - 8 and ore_roll > 0.997:
			blocks[cell] = 27
		elif cell.y < surface_height - 5 and ore_roll > 0.994:
			blocks[cell] = 26
		elif cell.y < surface_height - 4 and ore_roll > 0.991:
			blocks[cell] = 25
		elif ore_roll > 0.985:
			blocks[cell] = 24
	# Ruinas subterráneas poco frecuentes con cámaras y cofres antiguos.
	for rx in range(-WORLD_RADIUS + 7, WORLD_RADIUS - 7, 15):
		for rz in range(-WORLD_RADIUS + 7, WORLD_RADIUS - 7, 15):
			var ruin_roll: float = abs(sin(float(rx * 37 + rz * 91) * 0.071))
			if ruin_roll < 0.72:
				continue
			var floor_y := MIN_Y + 3 + int(abs(cos(float(rx * 13 - rz * 19) * 0.11)) * 3.0)
			var center := Vector3i(rx, floor_y, rz)
			for dx in range(-3, 4)):
				for dz in range(-3, 4)):
					for dy in range(0, 4)):
						var edge: bool = abs(dx) == 3 or abs(dz) == 3 or dy == 0 or dy == 3
						var cell: Vector3i = center + Vector3i(dx, dy, dz)
						if edge:
							blocks[cell] = 3
						else:
							blocks.erase(cell)
			blocks[center + Vector3i(0, 1, 0)] = 40
			blocks[center + Vector3i(2, 1, 2)] = 29
	if dimension_id == 0:
		_build_underground_dungeon()
		for x in range(-WORLD_RADIUS, WORLD_RADIUS):
			for z in range(-WORLD_RADIUS, WORLD_RADIUS):
				var ground_height := _height_at(x, z)
				if ground_height < WATER_LEVEL:
					for y in range(ground_height + 1, WATER_LEVEL + 1):
						var water_cell := Vector3i(x, y, z)
						if not blocks.has(water_cell):
							blocks[water_cell] = WATER_KIND
	if dimension_id == 0:
		_build_villages()


func _build_villages() -> void:
	village_centers.clear()
	var targets := [Vector2i(-14, -12), Vector2i(14, 12)]
	for target in targets:
		var best := Vector2i.ZERO
		var best_distance := 999999.0
		for dx in range(-6, 7):
			for dz in range(-6, 7):
				var candidate := Vector2i(target.x + dx, target.y + dz)
				if _biome_at(candidate.x, candidate.y) != 0:
					continue
				var ground := _height_at(candidate.x, candidate.y)
				if ground < WATER_LEVEL + 1:
					continue
				var distance := Vector2(candidate - target).length_squared()
				if distance < best_distance:
					best = candidate
					best_distance = distance
		if best_distance < 999999.0:
			_build_village(best.x, best.y, _height_at(best.x, best.y))
			village_centers.append(Vector3i(best.x, _height_at(best.x, best.y), best.y))

func _build_village(cx: int, cz: int, ground_y: int) -> void:
	# Camino central de piedra y tierra que conecta las casas.
	for z in range(-9, 11):
		for x in range(-1, 2):
			var path_cell := Vector3i(cx + x, ground_y, cz + z)
			blocks[path_cell] = 10 if abs(x) == 1 else 2
	# Tres viviendas pequeñas de madera con entrada, ventanas y techo.
	_build_village_house(Vector3i(cx - 7, ground_y, cz - 5))
	_build_village_house(Vector3i(cx + 3, ground_y, cz - 5))
	_build_village_house(Vector3i(cx - 2, ground_y, cz + 5))
	# Pequeña granja comunitaria con hileras de trigo listas para cosechar.
	for x in range(8, 13):
		for z in range(-2, 5):
			blocks[Vector3i(cx + x, ground_y, cz + z)] = 45
			if x % 2 == 0 and z % 2 == 0:
				blocks[Vector3i(cx + x, ground_y + 1, cz + z)] = 44
	# Plaza y puesto de trabajo comunitario.
	for x in range(-2, 3):
		for z in range(-1, 2):
			blocks[Vector3i(cx + x, ground_y, cz + z)] = 10
	blocks[Vector3i(cx, ground_y + 1, cz)] = 12
	blocks[Vector3i(cx - 1, ground_y + 1, cz)] = 29
	# Corral de madera para los animales de granja.
	for x in range(5, 11):
		for z in [6, 11]:
			blocks[Vector3i(cx + x, ground_y + 1, cz + z)] = 4
	for z in range(7, 11):
		for x in [5, 10]:
			blocks[Vector3i(cx + x, ground_y + 1, cz + z)] = 4
	# Postes de madera que marcan la entrada a la aldea.
	for side in [-2, 2]:
		for y in range(1, 4)):
			blocks[Vector3i(cx + side, ground_y + y, cz - 8)] = 4
		blocks[Vector3i(cx + side, ground_y + 4, cz - 8)] = 5
	# Faroles decorativos de vidrio junto al camino principal.
	# Se mantienen fuera de las viviendas, la granja y el paso central.
	for lamp_z in [2, 7]:
		for side in [-3, 3]:
			blocks[Vector3i(cx + side, ground_y + 1, cz + lamp_z)] = 10
			for lamp_y in range(2, 4)):
				blocks[Vector3i(cx + side, ground_y + lamp_y, cz + lamp_z)] = 4
			blocks[Vector3i(cx + side, ground_y + 4, cz + lamp_z)] = 73

func _build_village_house(origin: Vector3i) -> void:
	for x in range(5):
		for z in range(5):
			blocks[origin + Vector3i(x, 0, z)] = 9
			for y in range(1, 4)):
				var perimeter := x == 0 or x == 4 or z == 0 or z == 4
				if not perimeter:
					continue
				# Puerta frontal y dos ventanas abiertas.
				var doorway := z == 0 and x == 2 and y <= 2
				var window := y == 2 and ((x == 0 or x == 4) and z == 2)
				if doorway or window:
					continue
				blocks[origin + Vector3i(x, y, z)] = 4 if y == 1 else 9
			blocks[origin + Vector3i(x, 4, z)] = 9
	# Completa el techo para que el interior quede protegido de la lluvia.
	for roof_x in range(1, 4)):
		for roof_z in range(1, 4)):
			blocks[origin + Vector3i(roof_x, 4, roof_z)] = 9
	# Chimenea de piedra en la esquina trasera de la vivienda.
	for chimney_y in range(5, 8):
		blocks[origin + Vector3i(4, chimney_y, 4))] = 10
	# Ventanas laterales con vidrio transparente en las casas nuevas de las aldeas.
	for window_cell in [Vector3i(0, 2, 2), Vector3i(4, 2, 2)]:
		blocks[origin + window_cell] = 73
	blocks[origin + Vector3i(2, 1, 2)] = 12

func _spawn_village_residents() -> void:
	var resident_script: Script = load("res://scripts/village_resident.gd")
	if resident_script == null:
		push_warning("No se pudo cargar el sistema de habitantes.")
		return
	var resident_number := 0
	for center in village_centers:
		for offset in [Vector3(-1.5, 1.0, 1.5), Vector3(1.5, 1.0, 1.5)]:
			var resident := CharacterBody3D.new()
			resident.set_script(resident_script)
			resident.name = "VillageResident_%02d" % resident_number
			resident.add_to_group("village_residents")
			resident.position = Vector3(center.x, center.y + 1.0, center.z) + offset
			resident.set("home_position", resident.position)
			add_child(resident)
			resident_number += 1

func _tree_roll(x: int, z: int) -> float:
	return abs(sin(float(x * 127 + z * 311) * 0.173) * cos(float(x * 53 - z * 97) * 0.119))

func _add_tree(x: int, ground_y: int, z: int) -> void:
	var trunk_height := 3 + int(abs(sin(float(x * 13 + z * 7))) * 2.0)
	for y in range(ground_y, ground_y + trunk_height):
		blocks[Vector3i(x, y, z)] = 4
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			for dy in range(trunk_height - 1, trunk_height + 2):
				if abs(dx) + abs(dz) + abs(dy - trunk_height) <= 4 and not blocks.has(Vector3i(x + dx, ground_y + dy, z + dz)):
					blocks[Vector3i(x + dx, ground_y + dy, z + dz)] = 5

func _create_terrain_nodes() -> void:
	terrain_body = StaticBody3D.new()
	terrain_body.name = "GeneratedTerrain"
	add_child(terrain_body)
	terrain_mesh = MeshInstance3D.new()
	terrain_mesh.name = "TerrainMesh"
	terrain_mesh.material_override = terrain_material
	terrain_body.add_child(terrain_mesh)
	glass_mesh_instance = MeshInstance3D.new()
	glass_mesh_instance.name = "GlassBlocksMesh"
	glass_mesh_instance.material_override = glass_material
	terrain_body.add_child(glass_mesh_instance)
	open_door_mesh_instance = MeshInstance3D.new()
	open_door_mesh_instance.name = "OpenDoorsVisualOnly"
	open_door_mesh_instance.material_override = terrain_material
	terrain_body.add_child(open_door_mesh_instance)
	water_surface = Node3D.new()
	water_surface.name = "WaterSurface"
	water_surface.set_script(load("res://scripts/water_surface.gd"))
	add_child(water_surface)
	# Agrupa ediciones rápidas para evitar reconstruir la malla y la colisión
	# completa varias veces seguidas durante la minería o construcción.
	mesh_rebuild_timer = Timer.new()
	mesh_rebuild_timer.name = "MeshRebuildDebounce"
	mesh_rebuild_timer.one_shot = true
	mesh_rebuild_timer.wait_time = 0.10
	mesh_rebuild_timer.timeout.connect(_rebuild_mesh)
	add_child(mesh_rebuild_timer)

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
	elif kind == 6:
		base = Color(0.82, 0.73, 0.48)
	elif kind == 7:
		base = Color(0.88, 0.93, 1.0)
	elif kind == 9:
		base = Color(0.68, 0.46, 0.25)
	elif kind == 10:
		base = Color(0.55, 0.56, 0.59)
	elif kind == 12:
		base = Color(0.56, 0.34, 0.18)
	elif kind == 24:
		base = Color(0.12, 0.13, 0.15)
	elif kind == 25:
		base = Color(0.72, 0.40, 0.22)
	elif kind == 26:
		base = Color(0.72, 0.57, 0.45)
	elif kind == 27:
		base = Color(0.94, 0.75, 0.20)
	elif kind == 28:
		base = Color(0.20, 0.82, 0.90)
	elif kind == 29:
		base = Color(0.30, 0.31, 0.34)
	elif kind == 47:
		base = Color(0.78, 0.80, 0.84)
	elif kind == 48:
		base = Color(0.82, 0.12, 0.25)
	elif kind == 49:
		base = Color(0.55, 0.25, 0.88)
	elif kind == 50:
		base = Color(0.12, 0.58, 0.68)
	elif kind == 51:
		base = Color(0.22, 0.15, 0.16)
	elif kind == 52:
		base = Color(0.42, 0.70, 0.78)
	elif kind == 53:
		base = Color(0.26, 0.16, 0.34)
	elif kind == 54:
		base = Color(0.32, 0.10, 0.62)
	elif kind == 55:
		base = Color(0.96, 0.28, 0.08)
	elif kind == 56:
		base = Color(0.24, 0.88, 0.94)
	elif kind == 57:
		base = Color(0.70, 0.76, 0.86)
	elif kind == 58:
		base = Color(0.18, 0.08, 0.10)
	elif kind == 59:
		base = Color(0.68, 0.82, 0.96)
	elif kind == 60:
		base = Color(0.10, 0.07, 0.13)
	elif kind == 61:
		base = Color(0.20, 0.16, 0.28)
	elif kind == 62:
		base = Color(0.45, 0.12, 0.68)
	elif kind == 63:
		base = Color(0.30, 0.94, 0.96)
	elif kind == 40:
		base = Color(0.48, 0.25, 0.09)
	elif kind == 71:
		base = Color(0.78, 0.12, 0.08)
	elif kind == 72:
		base = Color(0.62, 0.48, 0.22)
	elif kind == 73:
		base = Color(0.58, 0.82, 0.91)
	elif kind == 74:
		base = Color(0.78, 0.66, 0.43)
	elif kind == 75:
		base = Color(0.24, 0.13, 0.09)
	elif kind == 76:
		base = Color(0.66, 0.68, 0.71)
	elif kind == 77:
		base = Color(0.34, 0.20, 0.13)
	elif kind == 78:
		base = Color(0.72, 0.91, 0.96)
	elif kind == 79 or kind == 81:
		base = Color(0.52, 0.55, 0.59)
	elif kind == 80:
		base = Color(0.47, 0.29, 0.16)
	elif kind == 82:
		base = Color(0.24, 0.13, 0.09)
	elif kind == 83 or kind == 84:
		base = Color(0.42, 0.23, 0.12)
	elif kind == 44:
		base = Color(0.72, 0.78, 0.24)
	elif kind == 45:
		base = Color(0.34, 0.22, 0.12)
	if face_index == 2:
		return base
	if face_index == 3:
		return base.darkened(0.35)
	return base.darkened(0.16)

	# Orientación almacenada por bloque para que la puerta conserve su dirección.
func _append_door_geometry(cell: Vector3, kind: int, orientation: int, vertices: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, indices: PackedInt32Array) -> void:
	# Panel vertical y delgado. Cerrada: hoja sobre el plano X; abierta: gira 90 grados.
	var half_size := Vector3(0.5, 0.5, 0.07)
	if kind == 84:
		half_size = Vector3(0.07, 0.5, 0.5)
	_append_stair_box(cell, half_size, Vector3.ZERO, kind, vertices, normals, colors, indices, -1, orientation)

func _append_stair_geometry(cell: Vector3, kind: int, orientation: int, vertices: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, indices: PackedInt32Array) -> void:
	# Escalera fija: el tramo alto queda hacia -Z y el bajo hacia +Z.
	_append_stair_box(cell, Vector3(0.5, 0.25, 0.5), Vector3(0.0, -0.25, 0.0), kind, vertices, normals, colors, indices, -1, orientation)
	_append_stair_box(cell, Vector3(0.5, 0.25, 0.25), Vector3(0.0, 0.25, -0.25), kind, vertices, normals, colors, indices, 3, orientation)

func _append_stair_box(cell: Vector3, half_size: Vector3, offset: Vector3, kind: int, vertices: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, indices: PackedInt32Array, skipped_face: int, orientation: int = 0) -> void:
	for face_index in range(FACES.size()):
		if face_index == skipped_face:
			continue
		var face: Array = FACES[face_index]
		var rotation_angle := float(int(posmod(orientation, 4))) * PI * 0.5
		var normal := Vector3(face[0]).rotated(Vector3.UP, rotation_angle)
		var rotated_offset := offset.rotated(Vector3.UP, rotation_angle)
		var start := vertices.size()
		for corner in face[1]:
			var local_corner: Vector3 = corner
			var scaled_corner := Vector3(local_corner.x * half_size.x * 2.0, local_corner.y * half_size.y * 2.0, local_corner.z * half_size.z * 2.0)
			vertices.append(cell + rotated_offset + scaled_corner.rotated(Vector3.UP, rotation_angle))
			normals.append(normal)
			colors.append(_color_for(kind, face_index))
		indices.append_array(PackedInt32Array([start, start+1, start+2, start, start+2, start+3]))

func _rebuild_mesh() -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var glass_vertices := PackedVector3Array()
	var glass_normals := PackedVector3Array()
	var glass_colors := PackedColorArray()
	var glass_indices := PackedInt32Array()
	var open_door_vertices := PackedVector3Array()
	var open_door_normals := PackedVector3Array()
	var open_door_colors := PackedColorArray()
	var open_door_indices := PackedInt32Array()
	for cell in blocks:
		var kind: int = blocks[cell]
		if kind == WATER_KIND:
			continue
		var orientation := int(block_rotations.get(cell, 0))
		if kind >= 80 and kind <= 82:
			_append_stair_geometry(Vector3(cell), kind, orientation, vertices, normals, colors, indices)
			continue
		if kind == 83:
			_append_door_geometry(Vector3(cell), kind, orientation, vertices, normals, colors, indices)
			continue
		if kind == 84:
			_append_door_geometry(Vector3(cell), kind, orientation, open_door_vertices, open_door_normals, open_door_colors, open_door_indices)
			continue
		var is_glass := kind == 73 or kind == 78
		for face_index in range(FACES.size()):
			var face: Array = FACES[face_index]
			var normal: Vector3i = face[0]
			if blocks.has(cell + normal):
				continue
			var corners: Array = face[1]
			var target_vertices := glass_vertices if is_glass else vertices
			var target_normals := glass_normals if is_glass else normals
			var target_colors := glass_colors if is_glass else colors
			var target_indices := glass_indices if is_glass else indices
			var start := target_vertices.size()
			for corner in corners:
				target_vertices.append(Vector3(cell) + corner)
				target_normals.append(Vector3(normal))
				target_colors.append(_color_for(kind, face_index))
			target_indices.append_array(PackedInt32Array([start, start+1, start+2, start, start+2, start+3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	if vertices.size() > 0:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	terrain_mesh.mesh = mesh
	var glass_arrays := []
	glass_arrays.resize(Mesh.ARRAY_MAX)
	glass_arrays[Mesh.ARRAY_VERTEX] = glass_vertices
	glass_arrays[Mesh.ARRAY_NORMAL] = glass_normals
	glass_arrays[Mesh.ARRAY_COLOR] = glass_colors
	glass_arrays[Mesh.ARRAY_INDEX] = glass_indices
	var glass_mesh := ArrayMesh.new()
	if glass_vertices.size() > 0:
		glass_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, glass_arrays)
	glass_mesh_instance.mesh = glass_mesh
	var open_door_arrays := []
	open_door_arrays.resize(Mesh.ARRAY_MAX)
	open_door_arrays[Mesh.ARRAY_VERTEX] = open_door_vertices
	open_door_arrays[Mesh.ARRAY_NORMAL] = open_door_normals
	open_door_arrays[Mesh.ARRAY_COLOR] = open_door_colors
	open_door_arrays[Mesh.ARRAY_INDEX] = open_door_indices
	var open_door_mesh := ArrayMesh.new()
	if open_door_vertices.size() > 0:
		open_door_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, open_door_arrays)
	open_door_mesh_instance.mesh = open_door_mesh
	if water_surface != null:
		water_surface.call("rebuild", blocks, WATER_KIND)
	for child in terrain_body.get_children():
		if child is CollisionShape3D:
			child.queue_free()
	var collision_mesh := ArrayMesh.new()
	if vertices.size() > 0:
		collision_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if glass_vertices.size() > 0:
		collision_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, glass_arrays)
	if collision_mesh.get_surface_count() > 0:
		var collision := CollisionShape3D.new()
		collision.shape = collision_mesh.create_trimesh_shape()
		terrain_body.add_child(collision)


func _build_dimension_fortress() -> void:
	var center := Vector2i(0, -17)
	if dimension_id == 2:
		center = Vector2i(-15, -10)
	var cx := center.x
	var cz := center.y
	var ground := _height_at(cx, cz)
	if dimension_id == 2 and not _is_sky_island(cx, cz):
		return
	if ground <= WATER_LEVEL:
		return
	var wall_kind := 10
	var pillar_kind := 4
	if dimension_id == 1:
		wall_kind = 51
		pillar_kind = 55
	elif dimension_id == 2:
		wall_kind = 52
		pillar_kind = 56
	elif dimension_id == 3:
		wall_kind = 61
		pillar_kind = 62
	for x in range(-5, 6):
		for z in range(-5, 6):
			blocks[Vector3i(cx + x, ground, cz + z)] = wall_kind
			if abs(x) == 5 or abs(z) == 5:
				for y in range(1, 4)):
					blocks[Vector3i(cx + x, ground + y, cz + z)] = wall_kind
	for dx in [-5, 5]:
		for dz in [-5, 5]:
			for y in range(1, 7):
				blocks[Vector3i(cx + dx, ground + y, cz + dz)] = pillar_kind
	for x in range(-1, 2):
		for z in range(-1, 2):
			blocks[Vector3i(cx + x, ground + 1, cz + z)] = 40
	blocks[Vector3i(cx, ground + 1, cz + 2)] = 12
	blocks[Vector3i(cx, ground + 4, cz)] = pillar_kind
	for y in range(1, 4)):
		blocks[Vector3i(cx, ground + y, cz - 5)] = 0


func _build_underground_dungeon() -> void:
	if dimension_id != 0:
		return
	dungeon_generation_applied = true
	# Cámara subterránea bajo la fortaleza principal, con acceso por escalera.
	var cx := 0
	var cz := -17
	var floor_y := MIN_Y + 1
	var surface_y := _height_at(cx + 13, cz)
	for x in range(-4, 5):
		for z in range(-4, 5):
			for y in range(floor_y, floor_y + 5):
				var edge := x == -4 or x == 4 or z == -4 or z == 4 or y == floor_y or y == floor_y + 4
				var cell := Vector3i(cx + x, y, cz + z)
				if edge:
					blocks[cell] = 3
				else:
					blocks.erase(cell)
	# Entrada oeste cerrada: necesita una llave antigua.
	blocks[Vector3i(cx - 4, floor_y + 1, cz)] = 72
	# Paso de la escalera hacia la cámara principal.
	for y in range(floor_y + 1, floor_y + 4):
		blocks.erase(Vector3i(cx + 4, y, cz))
	# Trampas en el suelo de la cámara.
	blocks[Vector3i(cx, floor_y, cz - 2)] = 71
	blocks[Vector3i(cx + 2, floor_y, cz + 1)] = 71
	# Cofre con llave garantizada en la cámara principal.
	blocks[Vector3i(cx, floor_y + 1, cz + 2)] = 40
	# Cámara secreta detrás de la puerta, con un segundo tesoro.
	for x in range(-11, -4):
		for z in range(cz - 3, cz + 4):
			for y in range(floor_y, floor_y + 5):
				var edge := x == -11 or x == -5 or z == cz - 3 or z == cz + 3 or y == floor_y or y == floor_y + 4
				var cell := Vector3i(x, y, z)
				if edge:
					blocks[cell] = 3
				else:
					blocks.erase(cell)
	blocks[Vector3i(-9, floor_y + 1, cz)] = 40
	for y in range(floor_y + 1, floor_y + 4):
		blocks.erase(Vector3i(-5, y, cz))
	# Escalera en zigzag simple que conecta la cámara con la superficie.
	var steps := maxi(1, surface_y - floor_y)
	for step in range(steps + 1):
		var sx := cx + 5 + step
		var sy := floor_y + step
		blocks[Vector3i(sx, sy, cz)] = 3
		var local_surface := _height_at(sx, cz)
		for clear_y in range(sy + 1, local_surface + 2):
			for side_z in range(cz - 1, cz + 2):
				blocks.erase(Vector3i(sx, clear_y, side_z))
		for side_z in [cz - 2, cz + 2]:
			blocks[Vector3i(sx, sy + 1, side_z)] = 3
	var exit_x := cx + 5 + steps
	for y in range(surface_y, surface_y + 4):
		for z in range(cz - 1, cz + 2):
			blocks.erase(Vector3i(exit_x, y, z))


func _build_dimension_portal() -> void:
	var ground := _height_at(0, 3)
	portal_position = Vector3(0, ground + 2.0, 3)
	for y in range(0, 4)):
		blocks[Vector3i(-1, ground + y, 3)] = 53
		blocks[Vector3i(1, ground + y, 3)] = 53
	for x in range(-1, 2):
		blocks[Vector3i(x, ground, 3)] = 53
		blocks[Vector3i(x, ground + 4, 3)] = 53
	for y in range(1, 4)):
		blocks[Vector3i(0, ground + y, 3)] = 54

func is_near_portal(player_position: Vector3) -> bool:
	return player_position.distance_to(portal_position) <= 4.5

func get_spawn_position() -> Vector3:
	return Vector3(0, _height_at(0, 0) + 1.2, 0)

func get_dimension_id() -> int:
	return dimension_id

func get_dimension_name() -> String:
	match dimension_id:
		1: return "Reino de Ceniza"
		2: return "Islas Celestes"
		3: return "Abismo Cristalino"
	return "Mundo Principal"

func switch_dimension(next_dimension: int) -> bool:
	if next_dimension < 0 or next_dimension > 3 or next_dimension == dimension_id:
		return false
	save_world()
	dimension_id = next_dimension
	blocks.clear()
	village_centers.clear()
	for child in get_children():
		if child != terrain_body and child != water_surface:
			child.queue_free()
	if not load_world():
		_build_initial_world()
		_build_dimension_fortress()
		_rebuild_mesh()
	_build_dimension_portal()
	_rebuild_mesh()
	_spawn_creatures()
	_spawn_hostile_creatures()
	_spawn_dimension_guardian()
	if dimension_id == 0:
		_spawn_village_residents()
		_spawn_farm_animals()
	return true

func get_block(cell: Vector3i) -> int:
	return int(blocks.get(cell, 0))

func get_block_orientation(cell: Vector3i) -> int:
	return int(block_rotations.get(cell, 0))

func can_place_block(cell: Vector3i, kind: int) -> bool:
	if cell.y < MIN_Y or cell.y > MAX_Y or kind < 1 or kind > 84:
		return false
	return not blocks.has(cell)

func set_block(cell: Vector3i, kind: int, orientation: int = 0) -> void:
	if cell.y < MIN_Y or cell.y > MAX_Y:
		return
	var next_kind := maxi(0, kind)
	var next_orientation := int(posmod(orientation, 4))
	if next_kind > 84:
		return
	if multiplayer.multiplayer_peer != null and not multiplayer.is_server():
		rpc_id(1, "request_set_block", cell, next_kind, next_orientation)
		return
	_apply_block_change(cell, next_kind, next_orientation)
	if multiplayer.multiplayer_peer != null and multiplayer.is_server():
		rpc("apply_remote_block", cell, next_kind, next_orientation)

func _apply_block_change(cell: Vector3i, kind: int, orientation: int = 0) -> void:
	var previous_kind := int(blocks.get(cell, 0))
	var previous_orientation := int(block_rotations.get(cell, 0))
	var next_orientation := int(posmod(orientation, 4))
	if previous_kind == kind and (kind < 80 or previous_orientation == next_orientation):
		return
	if kind == 0:
		blocks.erase(cell)
		block_rotations.erase(cell)
	else:
		blocks[cell] = kind
		if kind >= 80 and kind <= 84:
			block_rotations[cell] = next_orientation
		else:
			block_rotations.erase(cell)
	world_dirty = true
	_schedule_mesh_rebuild()

@rpc("any_peer", "call_remote", "reliable")
func request_set_block(cell: Vector3i, kind: int, orientation: int = 0) -> void:
	if not multiplayer.is_server():
		return
	if cell.y < MIN_Y or cell.y > MAX_Y or kind < 0 or kind > 84:
		return
	if cell.x < -WORLD_RADIUS - 64 or cell.x > WORLD_RADIUS + 64 or cell.z < -WORLD_RADIUS - 64 or cell.z > WORLD_RADIUS + 64:
		return
	var safe_orientation := int(posmod(orientation, 4))
	_apply_block_change(cell, kind, safe_orientation)
	rpc("apply_remote_block", cell, kind, safe_orientation)

@rpc("authority", "call_remote", "reliable")
func apply_remote_block(cell: Vector3i, kind: int, orientation: int = 0) -> void:
	if cell.y < MIN_Y or cell.y > MAX_Y or kind < 0 or kind > 84:
		return
	_apply_block_change(cell, kind, int(posmod(orientation, 4)))

func _on_network_peer_connected(peer_id: int) -> void:
	_send_world_snapshot(peer_id)

@rpc("any_peer", "call_remote", "reliable")
func request_world_snapshot() -> void:
	if not multiplayer.is_server():
		return
	_send_world_snapshot(multiplayer.get_remote_sender_id())

func _send_world_snapshot(peer_id: int) -> void:
	var entries: Array = []
	for cell in blocks.keys():
		entries.append([cell.x, cell.y, cell.z, int(blocks[cell]), int(block_rotations.get(cell, 0))])
	const CHUNK_SIZE := 128
	if entries.is_empty():
		rpc_id(peer_id, "receive_world_snapshot", [], true)
		return
	for start in range(0, entries.size(), CHUNK_SIZE):
		var chunk: Array = entries.slice(start, mini(start + CHUNK_SIZE, entries.size()))
		rpc_id(peer_id, "receive_world_snapshot", chunk, start + CHUNK_SIZE >= entries.size())

@rpc("authority", "call_remote", "reliable")
func receive_world_snapshot(chunk: Array, final_chunk: bool) -> void:
	if not multiplayer.has_multiplayer_peer() or multiplayer.is_server():
		return
	if not _snapshot_started:
		blocks.clear()
		_snapshot_started = true
	for entry in chunk:
		if entry is Array and (entry.size() == 4 or entry.size() == 5):
			var cell := Vector3i(int(entry[0]), int(entry[1]), int(entry[2]))
			var kind := int(entry[3])
			var orientation := int(posmod(int(entry[4]), 4)) if entry.size() >= 5 else 0
			if cell.y >= MIN_Y and cell.y <= MAX_Y and kind > 0 and kind <= 84:
				blocks[cell] = kind
				if kind >= 80 and kind <= 84 and orientation != 0:
					block_rotations[cell] = orientation
	if final_chunk:
		_snapshot_started = false
		world_dirty = true
		_rebuild_mesh()


func _schedule_mesh_rebuild() -> void:
	if mesh_rebuild_timer == null or not is_instance_valid(mesh_rebuild_timer):
		_rebuild_mesh()
		return
	mesh_rebuild_timer.start()

func _dimension_save_path() -> String:
	return "user://world_2027_dimension_%d.json" % dimension_id

func save_world() -> bool:
	# Escribe primero un archivo temporal y conserva una copia anterior.
	# Así se reduce el riesgo de perder el mundo si Android cierra la app
	# o se interrumpe el almacenamiento durante un guardado.
	var entries: Array = []
	for cell in blocks:
		entries.append([cell.x, cell.y, cell.z, blocks[cell], int(block_rotations.get(cell, 0))])
	var target_path := _dimension_save_path()
	var temporary_path := target_path + ".tmp"
	var backup_path := target_path + ".bak"
	var payload := JSON.stringify({
		"version": 2,
		"blocks": entries,
		"village_centers": village_centers.map(func(center: Vector3i): return [center.x, center.y, center.z]),
		"dungeon_generated": dungeon_generation_applied or dimension_id == 0
	})
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		push_warning("No se pudo abrir el archivo temporal del mundo: " + str(FileAccess.get_open_error()))
		return false
	file.store_string(payload)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary_path))
		push_warning("Falló la escritura del guardado temporal del mundo.")
		return false

	var target_absolute := ProjectSettings.globalize_path(target_path)
	var temporary_absolute := ProjectSettings.globalize_path(temporary_path)
	var backup_absolute := ProjectSettings.globalize_path(backup_path)
	if FileAccess.file_exists(backup_path):
		DirAccess.remove_absolute(backup_absolute)
	if FileAccess.file_exists(target_path):
		var backup_error := DirAccess.rename_absolute(target_absolute, backup_absolute)
		if backup_error != OK:
			DirAccess.remove_absolute(temporary_absolute)
			push_warning("No se pudo proteger el guardado anterior: " + str(backup_error))
			return false
	var commit_error := DirAccess.rename_absolute(temporary_absolute, target_absolute)
	if commit_error != OK:
		if FileAccess.file_exists(backup_path):
			DirAccess.rename_absolute(backup_absolute, target_absolute)
		push_warning("No se pudo finalizar el guardado del mundo: " + str(commit_error))
		return false
	if FileAccess.file_exists(backup_path):
		DirAccess.remove_absolute(backup_absolute)
	world_dirty = false
	return true

func load_world() -> bool:
	var path := _dimension_save_path()
	var backup_path := path + ".bak"
	if dimension_id == 0 and not FileAccess.file_exists(path) and not FileAccess.file_exists(backup_path) and FileAccess.file_exists(LEGACY_SAVE_PATH):
		path = LEGACY_SAVE_PATH
	var parsed: Variant = _read_world_data(path)
	# Recupera la copia anterior si la app se cerró durante el reemplazo
	# o si el archivo principal quedó incompleto.
	if parsed == null and path != LEGACY_SAVE_PATH and FileAccess.file_exists(backup_path):
		parsed = _read_world_data(backup_path)
	if parsed == null:
		return false
	blocks.clear()
	block_rotations.clear()
	village_centers.clear()
	for entry in parsed["blocks"]:
		if entry is Array and (entry.size() == 4 or entry.size() == 5):
			var cell := Vector3i(int(entry[0]), int(entry[1]), int(entry[2]))
			var kind := int(entry[3])
			blocks[cell] = kind
			if entry.size() >= 5 and kind >= 80 and kind <= 84:
				var orientation := int(posmod(int(entry[4]), 4))
				if orientation != 0:
					block_rotations[cell] = orientation
	var saved_centers: Variant = parsed.get("village_centers", [])
	if saved_centers is Array:
		for center_data in saved_centers:
			if center_data is Array and center_data.size() == 3:
				village_centers.append(Vector3i(int(center_data[0]), int(center_data[1]), int(center_data[2])))
	if dimension_id == 0 and village_centers.is_empty():
		_rebuild_village_centers_from_blocks()
	if dimension_id == 0 and not bool(parsed.get("dungeon_generated", false)):
		_build_underground_dungeon()
		dungeon_generation_applied = true
		save_world()
	_rebuild_mesh()
	world_dirty = false
	return true

func _rebuild_village_centers_from_blocks() -> void:
	# Migra mundos anteriores detectando el puesto central junto a la granja.
	for cell in blocks.keys():
		if int(blocks[cell]) != 12:
			continue
		var candidate: Vector3i = cell - Vector3i.UP
		var farmland_count := 0
		for x in range(candidate.x + 8, candidate.x + 13):
			for z in range(candidate.z - 2, candidate.z + 5):
				if int(blocks.get(Vector3i(x, candidate.y, z), 0)) == 45:
					farmland_count += 1
		if farmland_count >= 12 and not village_centers.has(candidate):
			village_centers.append(candidate)

func _read_world_data(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary or not parsed.has("blocks") or not parsed["blocks"] is Array:
		return null
	return parsed
