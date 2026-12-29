# MINECRAFT-2027 — Política de actualizaciones obligatorias

## Requisito aprobado
Cada vez que se publique una actualización nueva del juego, el cliente debe exigir que el jugador actualice antes de entrar al menú de partida o continuar jugando online. No habrá opción de omitir una actualización obligatoria. El objetivo es que todos jueguen con una versión compatible y segura.

## Comportamiento para el jugador
1. Al abrir el juego, comprobar la versión instalada y consultar el manifiesto oficial de actualizaciones.
2. Si no hay una versión nueva obligatoria, continuar normalmente.
3. Si hay una actualización obligatoria, mostrar versión, tamaño aproximado, cambios principales y progreso de descarga. Bloquear JUGAR y el acceso a partidas hasta completar la actualización.
4. Si se trata de contenido compatible (por ejemplo, recursos, texturas, sonidos, mapas o datos de mundo), descargar e instalar ese paquete desde el actualizador integrado, validar su integridad y activarlo de forma segura.
5. Si la actualización modifica código nativo, el ejecutable Godot, bibliotecas Android, permisos o componentes que Android no permite sustituir desde dentro de la app, descargar/abrir el flujo oficial de instalación de una APK nueva. Android debe mostrar su confirmación; la aplicación no intentará instalarse silenciosamente.
6. Después de instalar, reiniciar si hace falta, comprobar la versión y recién entonces habilitar el juego.

## Reglas técnicas y de seguridad
- Mantener un manifiesto HTTPS versionado con `latest_version`, `minimum_supported_version`, número de compilación, tipo de actualización, URL del paquete, tamaño, SHA-256, notas y compatibilidad de esquema de datos.
- Firmar el manifiesto o verificarlo mediante una firma criptográfica fijada en el cliente. No confiar solo en una URL ni en un número de versión enviado sin autenticación.
- Verificar SHA-256 y firma del paquete antes de activarlo/instalarlo; rechazar archivos incompletos, alterados o de una versión inferior.
- Publicar paquetes de contenido de forma atómica: descargar a una ubicación temporal, validar, y luego activar. Conservar la versión anterior para recuperación si falla.
- Mantener el instalador APK firmado con la misma clave de firma de la aplicación para que Android permita actualizarla conservando sus datos. No cambiar el application ID entre versiones.
- Nunca borrar mundos, perfil Google/Firebase, inventario ni configuraciones al actualizar. Ejecutar migraciones de datos versionadas y hacer copia de seguridad antes de cambios incompatibles.
- Reanudar descargas interrumpidas y permitir elegir Wi-Fi o datos móviles; la obligación de actualizar no debe provocar descargas parciales ni corrupción.
- Registrar el estado de actualización localmente: versión instalada, paquete validado, descarga pendiente y último manifiesto válido.
- Si no hay Internet, permitir el modo offline solo cuando exista un manifiesto previamente aceptado por validación de estructura y contenido, y este indique que la versión instalada sigue siendo válida. Si el cliente ya sabe que existe una actualización obligatoria, bloquear el juego hasta actualizar.
- La caché local del manifiesto no equivale a una verificación criptográfica: hasta incorporar firma digital, debe tratarse como una medida provisional, no como prueba de autenticidad.
- No descargar ni ejecutar código arbitrario como si fuera un paquete de recursos. Los paquetes dentro del juego deben limitarse a formatos de contenido permitidos y validados.

## Distribución Android
- Si el juego se distribuye por Google Play, usar Play In-App Updates (flujo flexible/inmediato según corresponda) y respetar los mecanismos de Google Play.
- Si se distribuye como APK independiente, el actualizador puede descargar la APK oficial y abrir el instalador del sistema Android. El jugador tendrá que confirmar la instalación y quizá habilitar el permiso de instalar aplicaciones desconocidas para esa fuente.
- Android no permite garantizar una sustitución silenciosa de la APK por una app común. Por eso, las actualizaciones de contenido pueden ser transparentes dentro del juego, pero las actualizaciones de código nativo requieren el flujo de instalación de Android.
- Las actualizaciones automáticas deben usar Wi-Fi por defecto, con una opción explícita para permitir datos móviles; la exigencia de actualizar se mantiene.

## Integración con cuentas y partidas
- La actualización debe conservar la sesión Google/Firebase, UID, mundos locales, preferencias y progreso sincronizado.
- Antes de conectarse a una partida online, el servidor debe rechazar clientes por debajo de `minimum_supported_version`.
- El servidor puede imponer una actualización obligatoria por seguridad, compatibilidad o mantenimiento.
- Las actualizaciones no deben requerir crear otra cuenta ni volver a registrar al jugador en el mismo dispositivo.

## Pruebas obligatorias antes de publicar
- Sin actualización disponible: el juego abre normalmente.
- Actualización de contenido: descarga, valida, activa y conserva el mundo.
- Actualización de APK: Android abre el instalador, actualiza sobre la versión anterior y conserva datos y sesión.
- Descarga interrumpida, archivo corrupto, falta de espacio y pérdida de conexión: no corromper la instalación ni los mundos.
- Versión antigua: el juego bloquea el acceso cuando el manifiesto indica que la actualización es obligatoria.
- Offline: comportamiento correcto según el último manifiesto firmado y verificado.
- Probar al menos ARM64 y los dispositivos Android objetivo, además de diferentes tamaños de pantalla y versiones admitidas.

## Estado de implementación (parcial)
- Implementado en Godot: autoload `UpdateManager`, consulta HTTPS al manifiesto remoto de GitHub, lectura de versión instalada, comparación semántica de versiones y señal de actualización obligatoria.
- Implementado parcialmente: caché local `user://last_valid_update_manifest.json` del último manifiesto que superó las validaciones de formato y campos. Si falla la consulta online, el juego puede usar esa caché para decidir si la versión instalada sigue admitida.
- Límite importante: la caché y el manifiesto todavía no tienen firma criptográfica ni autenticación independiente del transporte HTTPS; no deben describirse como criptográficamente verificados.
- Implementado en el menú: agrega el botón de actualización y bloquea JUGAR cuando el manifiesto indica una actualización obligatoria.
- Publicado un manifiesto inicial en `updates/manifest.json` con versión 0.1.0 y sin actualización pendiente.
- El botón abre el enlace de descarga configurado en el manifiesto. Todavía no descarga ni instala la APK dentro del juego.
- Pendiente: firma/verificación criptográfica del manifiesto y protección contra manipulación de la caché; descarga con reanudación; verificación SHA-256 y firma del paquete; flujo nativo Android para descargar/abrir el instalador; paquetes de contenido; integración con Play In-App Updates si se distribuye por Google Play; y pruebas reales de actualización conservando los mundos.
- No presentar el actualizador como completo ni la APK como actualizable hasta que estas etapas estén terminadas y probadas.
