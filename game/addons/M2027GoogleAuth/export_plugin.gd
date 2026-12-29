@tool
extends EditorPlugin

var export_plugin: AndroidExportPlugin

func _enter_tree() -> void:
    export_plugin = AndroidExportPlugin.new()
    add_export_plugin(export_plugin)

func _exit_tree() -> void:
    remove_export_plugin(export_plugin)
    export_plugin = null

class AndroidExportPlugin extends EditorExportPlugin:
    const PLUGIN_NAME := "M2027GoogleAuth"
    const GOOGLE_SERVICES_PLUGIN := "id 'com.google.gms.google-services'"
    const GOOGLE_SERVICES_VERSION := "id 'com.google.gms.google-services' version '4.4.2' apply false"

    func _supports_platform(platform) -> bool:
        return platform is EditorExportPlatformAndroid

    func _get_android_libraries(_platform, _debug: bool) -> PackedStringArray:
        return PackedStringArray([
            PLUGIN_NAME + "/bin/release/" + PLUGIN_NAME + "-release.aar"
        ])

    func _get_android_dependencies(_platform, _debug: bool) -> PackedStringArray:
        return PackedStringArray([
            "com.google.firebase:firebase-auth:23.2.0",
            "androidx.credentials:credentials:1.3.0",
            "androidx.credentials:credentials-play-services-auth:1.3.0",
            "com.google.android.libraries.identity.googleid:googleid:1.1.1",
            "org.jetbrains.kotlinx:kotlinx-coroutines-android:1.7.3"
        ])

    func _export_begin(features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
        if not features.has("android"):
            return
        var google_json := "res://android/build/google-services.json"
        if not FileAccess.file_exists(google_json):
            _clean_line("res://android/build/build.gradle", GOOGLE_SERVICES_PLUGIN)
            _clean_line("res://android/build/settings.gradle", GOOGLE_SERVICES_VERSION)
            push_warning("MINECRAFT-2027: falta android/build/google-services.json; Google Sign-In no funcionará hasta configurar Firebase.")
            return
        _insert_after(
            "res://android/build/build.gradle",
            "id 'org.jetbrains.kotlin.android'",
            GOOGLE_SERVICES_PLUGIN
        )
        _insert_after(
            "res://android/build/settings.gradle",
            "id 'org.jetbrains.kotlin.android' version versions.kotlinVersion",
            GOOGLE_SERVICES_VERSION
        )

    func _insert_after(file_path: String, anchor: String, new_line: String) -> void:
        if not FileAccess.file_exists(file_path):
            push_error("No se encontró el archivo Gradle: " + file_path)
            return
        var file := FileAccess.open(file_path, FileAccess.READ)
        if file == null:
            return
        var source := file.get_as_text()
        file.close()
        if source.contains(new_line):
            return
        var lines := source.split("\n")
        var output := PackedStringArray()
        var inserted := false
        for line in lines:
            output.append(line)
            if not inserted and line.strip_edges().begins_with(anchor):
                var indent := line.substr(0, line.length() - line.strip_edges().length())
                output.append(indent + new_line)
                inserted = true
        if not inserted:
            push_error("No se pudo insertar el plugin Google Services en " + file_path)
            return
        var target := FileAccess.open(file_path, FileAccess.WRITE)
        if target != null:
            target.store_string("\n".join(output))
            target.close()

    func _clean_line(file_path: String, line_to_remove: String) -> void:
        if not FileAccess.file_exists(file_path):
            return
        var file := FileAccess.open(file_path, FileAccess.READ)
        if file == null:
            return
        var source := file.get_as_text()
        file.close()
        source = source.replace(line_to_remove, "")
        var target := FileAccess.open(file_path, FileAccess.WRITE)
        if target != null:
            target.store_string(source)
            target.close()

    func _get_name() -> String:
        return PLUGIN_NAME
