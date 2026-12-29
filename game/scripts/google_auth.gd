extends Node

signal auth_ready(ready: bool, message: String)
signal auth_state_changed(signed_in: bool, user_data: Dictionary)
signal auth_success(user_data: Dictionary)
signal auth_failure(message: String)
signal id_token_received(token: String)
signal id_token_failed(message: String)

const SINGLETON_NAME := "M2027GoogleAuth"

var _native: Object
var _ready_for_auth := false
var status_message := "Todavía no se comprobó la configuración de Firebase."
var _last_user: Dictionary = {}

func _ready() -> void:
    if OS.get_name() != "Android":
        status_message = "El acceso con Google se habilita en Android."
        auth_ready.emit(false, status_message)
        return
    if not Engine.has_singleton(SINGLETON_NAME):
        status_message = "No se encontró el módulo nativo de Google. Se necesita exportar la APK con el complemento."
        auth_ready.emit(false, status_message)
        return
    _native = Engine.get_singleton(SINGLETON_NAME)
    _native.auth_ready.connect(_on_auth_ready)
    _native.auth_success.connect(_on_auth_success)
    _native.auth_failure.connect(_on_auth_failure)
    _native.auth_state_changed.connect(_on_auth_state_changed)
    _native.id_token_result.connect(_on_id_token_result)
    _native.id_token_error.connect(_on_id_token_error)
    _native.initialize()

func is_signed_in() -> bool:
    if _native == null or not _ready_for_auth:
        return false
    return bool(_native.isSignedIn())

func is_ready() -> bool:
    return _ready_for_auth

func current_user() -> Dictionary:
    if _native == null or not _ready_for_auth:
        return {}
    var data: Dictionary = _native.getCurrentUser()
    _last_user = data
    return data

func sign_in_with_google() -> void:
    if _native == null:
        auth_failure.emit("El complemento nativo de Google no está disponible en esta compilación.")
        return
    if not _ready_for_auth:
        auth_failure.emit("Firebase todavía no está configurado. Revisá la configuración de la aplicación.")
        return
    _native.signInWithGoogle()

func sign_out() -> void:
    if _native != null and _ready_for_auth:
        _native.signOut()

func request_id_token(force_refresh: bool = false) -> void:
    if _native == null or not _ready_for_auth or not is_signed_in():
        id_token_failed.emit("No hay una cuenta Google autenticada.")
        return
    _native.getIdToken(force_refresh)

func _on_auth_ready(ready: bool, message: String) -> void:
    _ready_for_auth = ready
    status_message = message
    auth_ready.emit(ready, message)
    if ready:
        _on_auth_state_changed(is_signed_in(), current_user())

func _on_auth_success(user_data: Dictionary) -> void:
    _last_user = user_data
    auth_success.emit(user_data)

func _on_auth_failure(message: String) -> void:
    auth_failure.emit(message)

func _on_auth_state_changed(signed_in: bool, user_data: Dictionary) -> void:
    _last_user = user_data
    auth_state_changed.emit(signed_in, user_data)

func _on_id_token_result(token: String) -> void:
    id_token_received.emit(token)

func _on_id_token_error(message: String) -> void:
    id_token_failed.emit(message)
