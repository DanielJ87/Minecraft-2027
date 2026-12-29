# MINECRAFT-2027 — Cuentas Google y progreso en la nube

## Comportamiento acordado
- La primera vez que se inicia el juego en un dispositivo, el jugador se registra/inicia sesión con Google.
- La identidad del juego se crea automáticamente a partir del identificador estable del proveedor (Firebase UID), no del nombre ni del correo.
- La sesión queda persistida de forma segura en el dispositivo. En aperturas posteriores no se vuelve a pedir el acceso mientras la sesión siga siendo válida.
- Al cambiar de celular, el jugador inicia sesión con la misma cuenta Google y recupera el progreso que haya sido sincronizado.
- El modo individual conserva una copia local y puede abrirse sin conexión después de la primera autenticación.
- Los cambios hechos sin conexión quedan pendientes y se sincronizan al recuperar Internet.
- Cerrar sesión es una acción explícita desde el perfil. Nunca se almacena la contraseña de Google.

## Arquitectura prevista
1. Google Sign-In para Android: flujo nativo de Google; no solicitar ni almacenar contraseñas.
2. Firebase Authentication: validar la identidad y emitir un UID estable para el perfil del juego.
3. Perfil del jugador: documento asociado al UID, con nombre visible, fecha de alta, versión de datos y preferencias no sensibles.
4. Guardado local: conservar mundos, inventario y configuración en el almacenamiento privado de la aplicación.
5. Sincronización en la nube: subir copias/versiones de los mundos y datos de progreso bajo el UID autenticado. La nube no debe reemplazar una partida local más reciente sin resolver primero el conflicto.
6. Reglas de seguridad: cada usuario solo puede leer y escribir documentos y archivos cuyo propietario sea su propio UID. El cliente nunca incluye claves privadas de servicio.

## Política de sincronización
- Cada guardado lleva schema_version, updated_at y un identificador de dispositivo generado por la aplicación.
- Subidas atómicas/versionadas; conservar al menos una versión anterior recuperable.
- Si dos dispositivos modificaron el mismo mundo sin conexión, no sobrescribir automáticamente: conservar ambas revisiones y pedir al jugador elegir cuál mantener o crear una copia.
- El progreso local se mantiene si la red falla. Mostrar estado: sincronizado, pendiente o conflicto.
- La restauración en un teléfono nuevo solo puede recuperar datos que hayan llegado correctamente a la nube desde el dispositivo anterior.

## Configuración necesaria antes de habilitar el inicio de sesión real
1. Crear un proyecto Firebase bajo la cuenta del propietario del juego.
2. Registrar la aplicación Android con el application_id definitivo del preset de Godot.
3. Activar Google como proveedor en Firebase Authentication.
4. Configurar el cliente OAuth Android y registrar las huellas SHA-1/SHA-256 de las claves de firma que se usarán.
5. Descargar el archivo de configuración Android correspondiente y guardarlo localmente en el proyecto de compilación; no subir secretos ni archivos privados al repositorio público.
6. Elegir e integrar un puente/plugin Android compatible con la versión de Godot utilizada para Google Sign-In y Firebase Auth.
7. Crear reglas de seguridad para Firestore/Storage y probar que un usuario no pueda leer datos de otro.
8. Probar alta, sesión persistente, cierre de sesión, cambio de dispositivo, modo sin conexión, reintentos y conflictos de sincronización.
9. Recién después de esas pruebas, activar el bloqueo del menú de juego para cuentas no autenticadas.

## Compatibilidad y seguridad
- La integración debe probarse en ARM64 y ARMv7 cuando las dependencias nativas lo permitan, y en distintas versiones Android admitidas por el juego.
- Si Google Play Services no está disponible o el dispositivo no puede completar el flujo de Google, mostrar un error claro; no simular un inicio de sesión exitoso.
- Los tokens se gestionan mediante el SDK/puente nativo y almacenamiento seguro del sistema. No registrar tokens en logs.
- Las claves de administración de Firebase nunca se incluyen en la APK ni en GitHub.
- Las reglas de Firebase deben aplicar el principio de mínimo privilegio; ocultar botones en el cliente no es una medida de seguridad.

## Estado
Preparación de arquitectura documentada. El inicio de sesión Google y la sincronización todavía no están activados en el juego. Para implementarlos y probarlos hacen falta el proyecto Firebase del propietario, el identificador Android definitivo y la integración nativa compatible. No se debe presentar una pantalla simulada como autenticación real.