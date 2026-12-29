extends Control

@onready var status_label: Label = $MenuPanel/Status
@onready var background: TextureRect = $Background

func _ready() -> void:
	if ResourceLoader.exists("res://assets/menu_bg.png"):
		background.texture = load("res://assets/menu_bg.png")
	else:
		status_label.text = "Falta incorporar assets/menu_bg.png"
	$MenuPanel/Buttons/Play.grab_focus()

func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/gameplay.tscn")

func _on_multiplayer_pressed() -> void:
	status_label.text = "MULTIJUGADOR: chat de texto y voz en desarrollo"

func _on_options_pressed() -> void:
	status_label.text = "OPCIONES: configuración disponible próximamente"

func _on_achievements_pressed() -> void:
	status_label.text = "LOGROS: se habilitarán con el progreso del mundo"

func _on_exit_pressed() -> void:
	get_tree().quit()
