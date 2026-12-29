extends Control

@onready var status_label: Label = $MenuPanel/Status
@onready var background: TextureRect = $Background
@onready var play_button: Button = $MenuPanel/Buttons/Play
@onready var google_button: Button = $MenuPanel/Buttons/GoogleLogin
@onready var update_button: Button = $MenuPanel/Buttons/Update

var _android_login_required := false
var _auth_ready := false
var _update_checked := false
var _update_required := false

func _ready() -> void:
    if ResourceLoader.exists("res://assets/menu_bg.png"):
        background.texture = load("res://assets/menu_bg.png")
    else:
        status_label.text = "Falta incorporar assets/menu_bg.png"

    _android_login_required = OS.get_name() == "Android"
    GoogleAuth.auth_ready.connect(_on_auth_ready)
    GoogleAuth.auth_state_changed.connect(_on_auth_state_changed)
    GoogleAuth.auth_failure.connect(_on_auth_failure)
    UpdateManager.check_finished.connect(_on_update_check_finished)

    google_button.visible = _android_login_required
    update_button.visible = false
    play_button.disabled = true
    if _android_login_required:
        status_label.text = "Comprobando cuenta y actualizaciones..."
        _on_auth_ready(GoogleAuth.is_ready(), GoogleAuth.status_message)
    else:
        status_label.text = "Comprobando actualizaciones..."
        google_button.visible = false
    if UpdateManager.check_complete:
        _on_update_check_finished(UpdateManager.update_required, "Comprobación de versiones completada.")
    $MenuPanel/Buttons/Play.grab_focus()

func _on_update_check_finished(required: bool, message: String) -> void:
    _update_checked = true
    _update_required = required
    if UpdateManager.verification_failed_without_cache:
        status_label.text = message
        play_button.disabled = true
        update_button.visible = false
        return
    update_button.visible = required
    update_button.disabled = UpdateManager.package_url.is_empty()
    if required:
        status_label.text = "ACTUALIZACIÓN OBLIGATORIA " + UpdateManager.latest_version + "\n" + UpdateManager.release_notes
        play_button.disabled = true
        return
    if not message.is_empty() and not message.begins_with("Juego actualizado"):
        status_label.text = message
    _refresh_play_access()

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
    if signed_in:
        var player_name := str(user_data.get("name", "Jugador"))
        google_button.text = "CERRAR SESIÓN"
        if not _update_required:
            status_label.text = "Cuenta conectada: " + player_name
    else:
        google_button.text = "INICIAR SESIÓN CON GOOGLE"
        if not _update_required:
            status_label.text = "Iniciá sesión con Google para jugar y crear tu perfil."
    _refresh_play_access()

func _refresh_play_access() -> void:
    if not _update_checked or _update_required or UpdateManager.verification_failed_without_cache:
        play_button.disabled = true
        return
    if _android_login_required:
        play_button.disabled = not GoogleAuth.is_signed_in()
    else:
        play_button.disabled = false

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

func _on_update_pressed() -> void:
    if UpdateManager.package_url.is_empty():
        status_label.text = "La actualización está anunciada, pero todavía no se publicó el instalador."
        return
    UpdateManager.open_update_page()

func _on_play_pressed() -> void:
    if _update_required or not _update_checked:
        status_label.text = "Tenés que completar la actualización antes de jugar."
        return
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
