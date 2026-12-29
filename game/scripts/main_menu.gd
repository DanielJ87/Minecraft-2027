extends Control

@onready var status_label: Label = $MenuPanel/Status
@onready var background: TextureRect = $Background
@onready var play_button: Button = $MenuPanel/Buttons/Play
@onready var google_button: Button = $MenuPanel/Buttons/GoogleLogin

var _android_login_required := false
var _auth_ready := false

func _ready() -> void:
    if ResourceLoader.exists("res://assets/menu_bg.png"):
        background.texture = load("res://assets/menu_bg.png")
    else:
        status_label.text = "Falta incorporar assets/menu_bg.png"

    _android_login_required = OS.get_name() == "Android"
    GoogleAuth.auth_ready.connect(_on_auth_ready)
    GoogleAuth.auth_state_changed.connect(_on_auth_state_changed)
    GoogleAuth.auth_failure.connect(_on_auth_failure)

    google_button.visible = _android_login_required
    play_button.disabled = _android_login_required
    if _android_login_required:
        status_label.text = "Comprobando cuenta de Google..."
    else:
        status_label.text = "Modo PC: acceso local disponible."
        play_button.disabled = false
        google_button.visible = false
    if _android_login_required:
        _on_auth_ready(GoogleAuth.is_ready(), GoogleAuth.status_message)
    $MenuPanel/Buttons/Play.grab_focus()

func _on_auth_ready(ready: bool, message: String) -> void:
    _auth_ready = ready
    if not ready:
        google_button.disabled = true
        status_label.text = "CONFIGURACIÓN PENDIENTE: " + message
        play_button.disabled = true
        return
    google_button.disabled = false
    _update_account_state()

func _on_auth_state_changed(signed_in: bool, user_data: Dictionary) -> void:
    if not _android_login_required:
        return
    play_button.disabled = not signed_in
    if signed_in:
        var player_name := str(user_data.get("name", "Jugador"))
        status_label.text = "Cuenta conectada: " + player_name
        google_button.text = "CERRAR SESIÓN"
    else:
        status_label.text = "Iniciá sesión con Google para jugar y crear tu perfil."
        google_button.text = "INICIAR SESIÓN CON GOOGLE"

func _update_account_state() -> void:
    var signed_in := GoogleAuth.is_signed_in()
    var user_data := GoogleAuth.current_user() if signed_in else {}
    _on_auth_state_changed(signed_in, user_data)

func _on_google_login_pressed() -> void:
    if not _auth_ready:
        status_label.text = "Firebase todavía no está configurado."
        return
    if GoogleAuth.is_signed_in():
        GoogleAuth.sign_out()
    else:
        google_button.disabled = true
        status_label.text = "Abriendo el acceso seguro de Google..."
        GoogleAuth.sign_in_with_google()
        google_button.disabled = false

func _on_auth_failure(message: String) -> void:
    status_label.text = "No se pudo iniciar sesión: " + message
    google_button.disabled = not _auth_ready

func _on_play_pressed() -> void:
    if _android_login_required and not GoogleAuth.is_signed_in():
        status_label.text = "Primero iniciá sesión con tu cuenta Google."
        return
    get_tree().change_scene_to_file("res://scenes/gameplay.tscn")

func _on_multiplayer_pressed() -> void:
    status_label.text = "MULTIJUGADOR: chat de texto y voz en desarrollo"

func _on_options_pressed() -> void:
    status_label.text = "OPCIONES: configuración disponible próximamente"

func _on_achievements_pressed() -> void:
    status_label.text = "LOGROS: se habilitarán con el progreso del mundo"

func _on_exit_pressed() -> void:
    get_tree().quit()
