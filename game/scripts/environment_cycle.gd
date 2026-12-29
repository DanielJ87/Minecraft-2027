extends Node

## Ciclo ambiental ligero para el mundo principal y dimensiones.
## Un día completo dura 15 minutos reales y no requiere efectos costosos.

const DAY_LENGTH_SECONDS := 900.0
const SAVE_PATH := "user://world_clock.cfg"

var time_of_day := 0.28
var save_timer := 0.0
var sun: DirectionalLight3D
var world_environment: WorldEnvironment
var sky_material: ProceduralSkyMaterial
var clock_label: Label

func _ready() -> void:
	sun = get_parent().get_node_or_null("Sun") as DirectionalLight3D
	world_environment = get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world_environment != null and world_environment.environment != null:
		var sky := world_environment.environment.sky
		if sky != null and sky.sky_material is ProceduralSkyMaterial:
			sky_material = sky.sky_material as ProceduralSkyMaterial
	_load_clock()
	_create_clock_label()
	_apply_lighting()

func _process(delta: float) -> void:
	time_of_day = fposmod(time_of_day + delta / DAY_LENGTH_SECONDS, 1.0)
	_apply_lighting()
	save_timer += delta
	if save_timer >= 60.0:
		save_timer = 0.0
		_save_clock()

func _apply_lighting() -> void:
	var sun_height := sin(time_of_day * TAU)
	var daylight := clampf((sun_height + 0.16) / 0.72, 0.0, 1.0)
	var warmth := clampf(1.0 - absf(time_of_day - 0.25) * 4.0, 0.0, 1.0)
	if sun != null:
		sun.rotation = Vector3(deg_to_rad(-sun_height * 65.0), time_of_day * TAU, 0.0)
		sun.light_energy = lerpf(0.06, 1.15, daylight)
		sun.light_color = Color(1.0, lerpf(0.62, 0.96, daylight), lerpf(0.42, 0.88, daylight))
	if world_environment != null and world_environment.environment != null:
		world_environment.environment.ambient_light_energy = lerpf(0.18, 0.82, daylight)
	if sky_material != null:
		sky_material.sky_top_color = Color(0.012, 0.018, 0.055).lerp(Color(0.16, 0.38, 0.68), daylight)
		sky_material.sky_horizon_color = Color(0.025, 0.035, 0.09).lerp(Color(0.62, 0.78, 0.91), daylight)
		sky_material.ground_bottom_color = Color(0.008, 0.012, 0.025).lerp(Color(0.16, 0.20, 0.12), daylight)
		sky_material.ground_horizon_color = Color(0.018, 0.025, 0.045).lerp(Color(0.42, 0.48, 0.34), daylight)
	if is_instance_valid(clock_label):
		clock_label.text = _format_time()

func _create_clock_label() -> void:
	var layer := CanvasLayer.new()
	layer.name = "WorldClockHUD"
	layer.layer = 3
	add_child(layer)
	clock_label = Label.new()
	clock_label.name = "WorldClock"
	clock_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	clock_label.position = Vector2(-150.0, 18.0)
	clock_label.size = Vector2(132.0, 30.0)
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock_label.add_theme_font_size_override("font_size", 17)
	clock_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	clock_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	clock_label.add_theme_constant_override("shadow_offset_x", 2)
	clock_label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(clock_label)

func _format_time() -> String:
	var total_minutes := int(time_of_day * 1440.0)
	var hours := int(total_minutes / 60) % 24
	var minutes := total_minutes % 60
	return "%02d:%02d" % [hours, minutes]

func _load_clock() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		time_of_day = clampf(float(config.get_value("world", "time_of_day", time_of_day)), 0.0, 0.9999)

func _save_clock() -> void:
	var config := ConfigFile.new()
	config.set_value("world", "time_of_day", time_of_day)
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_warning("No se pudo guardar el reloj del mundo: %s" % error_string(error))
