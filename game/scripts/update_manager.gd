extends Node
## Comprobador remoto de versiones. No instala APK silenciosamente.
signal check_finished(update_required: bool, message: String)
signal update_available(version: String, notes: String, package_url: String)

const MANIFEST_URL := "https://raw.githubusercontent.com/DanielJ87/Minecraft-2027/main/updates/manifest.json"
const REQUEST_TIMEOUT := 15.0

var installed_version := "0.1.0"
var latest_version := "0.1.0"
var minimum_supported_version := "0.1.0"
var update_required := false
var package_url := ""
var release_notes := ""
var check_complete := false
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
    check_complete = false
    last_error = ""
    var headers := PackedStringArray(["Cache-Control: no-cache"])
    var error := _request.request(MANIFEST_URL, headers, HTTPClient.METHOD_GET)
    if error != OK:
        last_error = "No se pudo iniciar la comprobación de actualizaciones."
        check_complete = true
        check_finished.emit(false, last_error)

func _on_manifest_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
    if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
        last_error = "No se pudo verificar si hay actualizaciones. Revisá tu conexión."
        check_complete = true
        check_finished.emit(false, last_error)
        return
    var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
    if not parsed is Dictionary:
        last_error = "El manifiesto de actualizaciones no es válido."
        check_complete = true
        check_finished.emit(false, last_error)
        return
    var manifest: Dictionary = parsed
    latest_version = str(manifest.get("latest_version", installed_version))
    minimum_supported_version = str(manifest.get("minimum_supported_version", installed_version))
    package_url = str(manifest.get("package_url", ""))
    release_notes = str(manifest.get("release_notes", ""))
    var is_newer := _compare_versions(latest_version, installed_version) > 0
    var below_minimum := _compare_versions(installed_version, minimum_supported_version) < 0
    update_required = bool(manifest.get("mandatory", false)) and (is_newer or below_minimum)
    check_complete = true
    if update_required:
        var message := "Actualización obligatoria " + latest_version + ". " + release_notes
        update_available.emit(latest_version, release_notes, package_url)
        check_finished.emit(true, message)
    else:
        check_finished.emit(false, "Juego actualizado. Versión " + installed_version)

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
