# MINECRAFT 2027 — juego sandbox voxel original

Proyecto propio de mundo 3D de bloques. No es una copia ni una distribución del juego Minecraft oficial.

## Motor y estructura
- Motor objetivo: Godot 4.3, renderer Compatibility para Android.
- Proyecto del juego: carpeta `game/`.
- Escena de entrada: `game/scenes/main.tscn`.
- Menú gráfico: `game/scripts/main_menu.gd`.
- Mundo y bloques: `game/scripts/block_world.gd`.
- Jugador y controles: `game/scripts/player_controller.gd`.
- Imagen de entrada: `game/assets/menu_bg.png`.

## Sistemas ya incorporados al código
- Menú de entrada con imagen y botones.
- Generación procedural inicial de terreno con césped, tierra y piedra.
- Árboles voxel con troncos y hojas.
- Cámara en tercera persona y movimiento del jugador.
- Romper y colocar bloques mediante raycast.
- Controles táctiles en pantalla para caminar, saltar, romper, colocar y guardar.
- Guardado/carga local de bloques en `user://world_2027.json`.
- Cielo procedural e iluminación direccional.

## Estado honesto
Estos sistemas están incorporados al código fuente, pero todavía requieren importación, ejecución y pruebas en Godot 4.3. No se declara una compilación APK ni compatibilidad confirmada con dispositivos Android hasta completar esas pruebas. El mundo actual es una primera base técnica: aún faltan chunks optimizados, biomas variados, agua, cuevas, inventario/crafting, criaturas, audio, ciclo día/noche y pruebas de rendimiento.

## Abrir el proyecto
Abrir Godot 4.3 e importar el proyecto ubicado en `game/project.godot`.
