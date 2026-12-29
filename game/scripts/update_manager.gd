extends Node
## Comprueba versiones y conserva el último manifiesto válido por esquema para el modo sin conexión.
## Nunca instala APK silenciosamente: Android requiere confirmación del usuario.
signal check_finished(update_required: bool, message: String)
signal update_available(version: String, notes: String, package_url: String)

const MANIFEST_URL := "https://raw.githubusercontent.com/DanielJ87/Minecraft-2027/main/updates/manifest.json"
const CACHE_PATH := "user://last_valid_update_manifest.json"
const REQUEST_TIMEOUT := 15.0

var installed_version := "0.1.0"
var latest_version := "0.1.0"
var minimum_supported_version := "0.1.0"
var update_required := false
var package_url := ""
var release_notes := ""
var check_complete := false
var verification_failed_without_cache := false
var using_cached_manifest := false
var last_error := ""

var _request: HTTPRequest

func _ready() -> void:
    installed_version = str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
    _request = HTTPRequest.new()
    _request.timeout = REQUEST_TIMEOUT
    add_child(_request)
    _request.request_completed.connect(_on_manifest_completed)
    call_deferred("check_for_updates")

func check_for_updates() -> void:
    if _request.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
        return
    check_complete = false
    verification_failed_without_cache = false
    using_cached_manifest = false
    last_error = ""
    var headers := PackedStringArray(["Cache-Control: no-cache"])
    var error := _request.request(MANIFEST_URL, headers, HTTPClient.METHOD_GET)
    if error != OK:
        _use_cached_manifest("No se pudo iniciar la comprobación online.")

func _on_manifest_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
    if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
        _use_cached_manifest("No se pudo verificar la versión online.")
        return
    var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
    if not _is_valid_manifest(parsed):
        _use_cached_manifest("El manifiesto remoto no es válido.")
        return
    _apply_manifest(parsed)
    var file := FileAccess.open(CACHE_PATH, FileAccess.WRITE)
    if file != null:
        file.store_string(JSON.stringify(parsed))
    check_complete = true
    verification_failed_without_cache = false
    using_cached_manifest = false
    _emit_check_result("Verificación online completada.")

func _use_cached_manifest(reason: String) -> void:
    last_error = reason
    if FileAccess.file_exists(CACHE_PATH):
        var file := FileAccess.open(CACHE_PATH, FileAccess.READ)
        if file != null:
            var cached: Variant = JSON.parse_string(file.get_as_text())
            if _is_valid_manifest(cached):
                _apply_manifest(cached)
                check_complete = true
                using_cached_manifest = true
                verification_failed_without_cache = false
                _emit_check_result("Sin conexión: se utilizó el último manifiesto válido guardado.")
                return
    check_complete = true
    verification_failed_without_cache = true
    update_required = false
    package_url = ""
    release_notes = ""
    check_finished.emit(false, "No se pudo verificar la versión y no hay una verificación guardada. Conectate a Internet antes de jugar por primera vez.")

func _is_valid_manifest(value: Variant) -> bool:
    if not value is Dictionary:
        return false
    var data: Dictionary = value
    var latest := str(data.get("latest_version", ""))
    var minimum := str(data.get("minimum_supported_version", ""))
    if latest.is_empty() or minimum.is_empty():
        return false
    if not _version_is_well_formed(latest) or not _version_is_well_formed(minimum):
        return false
    if _compare_versions(latest, minimum) < 0:
        return false
    return true

func _version_is_well_formed(version: String) -> bool:
    var parts := version.trim_prefix("v").split(".")
    if parts.is_empty() or parts.size() > 3:
        return false
    for part in parts:
        if part.is_empty() or not part.is_valid_int() or int(part) < 0:
            return false
    return true

func _apply_manifest(manifest: Dictionary) -> void:
    latest_version = str(manifest.get("latest_version", installed_version))
    minimum_supported_version = str(manifest.get("minimum_supported_version", installed_version))
    var candidate_url := str(manifest.get("package_url", ""))
    package_url = candidate_url if candidate_url.begins_with("https://") else ""
    release_notes = str(manifest.get("release_notes", ""))
    var is_newer := _compare_versions(latest_version, installed_version) > 0
    var below_minimum := _compare_versions(installed_version, minimum_supported_version) < 0
    update_required = bool(manifest.get("mandatory", false)) and (is_newer or below_minimum)

func _emit_check_result(prefix: String) -> void:
    if update_required:
        var message := "Actualización obligatoria " + latest_version + ". " + release_notes
        update_available.emit(latest_version, release_notes, package_url)
        check_finished.emit(true, message)
    else:
        check_finished.emit(false, prefix + " Versión instalada: " + installed_version)

func open_update_page() -> void:
    if package_url.begins_with("https://"):
        OS.shell_open(package_url)

func _compare_versions(a: String, b: String) -> int:
    var left := a.trim_prefix("v").split(".")
    var right := b.trim_prefix("v").split(".")
    for index in range(3):
        var l := int(left[index]) if index < left.size() else 0
        var r := int(right[index]) if index < right.size() else 0
        if l > r:
            return 1
        if l < r:
            return -1
    return 0
