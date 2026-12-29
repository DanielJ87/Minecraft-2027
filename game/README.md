# MINECRAFT 2027 — juego sandbox voxel original

Proyecto propio de mundo 3D de bloques. No es una copia ni una distribución del juego Minecraft oficial.

## Motor y estructura
- Motor: Godot 4.3, renderer Compatibility para Android.
- Proyecto del juego: carpeta `game/`.
- Escena de entrada: `game/scenes/main.tscn`.
- Menú: `game/scripts/main_menu.gd`.
- Mundo y bloques: `game/scripts/block_world.gd`.
- Jugador y controles: `game/scripts/player_controller.gd`.
- Imagen de entrada: `game/assets/menu_bg.png`.

## Sistemas incorporados al código
- Menú de entrada con imagen y botones.
- Generación procedural inicial de terreno con césped, tierra y piedra.
- Árboles voxel con troncos y hojas.
- Cámara en tercera persona y movimiento del jugador.
- Romper y colocar bloques mediante raycast.
- Controles táctiles para caminar, saltar, romper, colocar y guardar.
- Guardado/carga local de bloques.
- Cielo e iluminación direccional.

## Preparación Android
- Se agregó `game/export_presets.cfg` con un preset Android de Godot.
- El preset contempla ARMv7 y ARM64 para ampliar la compatibilidad de procesadores.
- Se agregó el workflow `.github/workflows/android-godot-apk.yml` para instalar Godot 4.3, sus plantillas, Java y Android SDK, validar el proyecto y exportar una APK de depuración del juego Godot.
- La APK solo se considerará válida cuando el workflow termine correctamente y el archivo se instale y ejecute en dispositivos reales. La compilación automatizada no sustituye esas pruebas.

## Estado y trabajo pendiente
La exportación Android quedó preparada en el repositorio, pero todavía no se confirma una APK funcional. El mundo actual sigue siendo una base técnica y requiere ampliación y pruebas. Faltan, entre otros sistemas, chunks optimizados, biomas, agua, cuevas, inventario/crafting, criaturas, audio, ciclo día/noche, multijugador y optimización de rendimiento.

## Abrir el proyecto
Importar `game/project.godot` desde Godot 4.3.
