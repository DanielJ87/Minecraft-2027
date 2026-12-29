# MINECRAFT-2027 — Chat en línea: texto y voz

## Alcance aprobado
El juego incorporará únicamente dos canales de comunicación entre jugadores:
1. Chat de texto dentro de la partida.
2. Chat de voz dentro de la partida, activado voluntariamente por el jugador.

Quedan fuera de alcance el chat por proximidad, los canales sociales externos y otras funciones de comunicación no solicitadas.

## Experiencia prevista
- Panel de chat de texto integrado a la partida, con mensajes asociados al jugador y a la sala/partida actual.
- Envío de mensajes mediante teclado físico o teclado en pantalla en Android.
- Indicador visible de conexión y estado del envío; los mensajes no enviados no deben mostrarse como entregados.
- Chat de voz con permiso de micrófono solicitado por Android solo cuando el jugador active la función.
- Controles claros para activar/desactivar el micrófono y silenciar el audio recibido.
- El micrófono debe permanecer apagado por defecto y nunca activarse sin una acción explícita.
- Si se pierde Internet, informar que el chat en línea no está disponible; el modo individual offline debe seguir funcionando.

## Arquitectura técnica prevista
- El transporte de mensajes de texto debe usar una conexión persistente autenticada (por ejemplo, WebSocket seguro/TLS) vinculada a la identidad del jugador y a la sala.
- El servidor debe validar identidad, pertenencia a la sala, tamaño y frecuencia de mensajes. No confiar en el nombre de usuario enviado por el cliente.
- El chat de voz requiere transporte de audio en tiempo real (WebRTC con un servicio de señalización y relay/TURN o infraestructura equivalente). No se debe intentar enviar audio como mensajes de texto ni simular una llamada con botones.
- La identidad debe integrarse con el sistema de cuentas Google/Firebase definido en `GOOGLE_ACCOUNT_AND_CLOUD_SAVE.md`; el servidor verificará tokens y asociará el UID con la sesión.
- El servicio de chat y voz debe ser independiente del guardado local y no impedir jugar en solitario.
- No contratar ni desplegar infraestructura paga sin autorización expresa del propietario.

## Controles por jugador: silenciar y bloquear
- **Silenciar:** opción individual para dejar de escuchar la voz de un jugador sin expulsarlo de la partida. El jugador silenciado puede seguir apareciendo en el chat de texto; silenciar no le envía una notificación.
- **Bloquear:** opción individual más estricta que silencia su voz y oculta sus mensajes de texto para quien lo bloqueó. El sistema debe impedir la comunicación directa entre ambos dentro de los servicios del juego, sin expulsar automáticamente a ninguno de la partida.
- La lista de jugadores silenciados y bloqueados debe guardarse en el perfil del usuario y sincronizarse entre sus dispositivos cuando la cuenta esté conectada.
- Los controles deben estar disponibles desde la lista de jugadores y el chat, con confirmación clara antes de bloquear y una opción para desbloquear desde configuración.
- El servidor debe aplicar las restricciones de bloqueo al entregar mensajes; ocultarlos solo en la interfaz no es suficiente. El silencio de voz puede aplicarse en el cliente receptor.
- No informar al jugador afectado quién lo silenció o bloqueó.

## Seguridad y privacidad
- Solicitar el permiso de micrófono solo al activar el chat de voz.
- Push-to-talk o activación manual como comportamiento inicial; nada de transmisión automática al entrar a una partida.
- Proporcionar controles para silenciar el propio micrófono y el audio recibido.
- Validar y limitar mensajes para reducir spam y abuso.
- No grabar ni almacenar audio por defecto.
- Definir límites de longitud, frecuencia y retención de mensajes antes de habilitar el servicio público.
- Proteger endpoints con autenticación, autorización por sala, límites de uso y conexiones cifradas.
- La interfaz debe explicar con claridad cuándo el micrófono está transmitiendo.

## Orden de implementación
1. Definir el protocolo de salas y la autenticación del servidor usando el UID de la cuenta del juego.
2. Implementar el servicio y la interfaz funcional de chat de texto; probar mensajes entre dos clientes reales.
3. Implementar señalización y transporte WebRTC/relay para voz; integrar permisos Android y controles de micrófono.
4. Probar reconexión, desconexión, cambio de sala, permisos denegados, latencia y consumo de datos en Android y PC.
5. Habilitar el acceso desde el menú solo cuando los servicios estén configurados y disponibles.

## Estado de implementación (primera etapa)
- Se agregó una interfaz de chat de texto a la escena de partida y un cliente WebSocket que exige token de identidad, sala y UID antes de enviar mensajes.
- Se agregó un servicio Node.js con verificación de Firebase ID token, separación por salas, límite de 300 caracteres, límite de frecuencia, lista de bloqueos aplicada por el servidor y un relay de señalización reservado para WebRTC.
- Se agregaron controles de silenciar y bloquear por jugador. Las listas se guardan localmente; el bloqueo se envía al servidor para filtrar mensajes de esa sesión.
- Se agregaron pruebas automatizadas de autenticación, aislamiento de salas, bloqueo y longitud de mensajes, ejecutadas por GitHub Actions.
- **Todavía no está listo para uso público:** falta conectar el cliente a una sesión Google/Firebase real y al sistema de salas/partidas del juego, desplegar el servicio con credenciales Firebase seguras y probar dos dispositivos reales.
- **El chat de voz todavía no transmite audio.** El servidor solo reserva el canal de señalización; el botón permanece deshabilitado. La extensión `godotengine/webrtc-native` no resuelve por sí sola el audio: el mantenedor confirmó que Godot WebRTC no ofrece actualmente soporte de media streams en esa extensión. Para Android se debe integrar un puente nativo basado en una implementación WebRTC que sí exponga pistas de audio, con captura/reproducción, permiso de micrófono y TURN. No se debe presentar la señalización como una llamada funcional.
- **Autorización de salas pendiente:** el servidor valida el Firebase ID token y separa conexiones por `room_id`, pero todavía no verifica que ese jugador pertenezca a esa partida. Antes de producción, el servidor de partidas debe emitir/validar tickets de sala o proporcionar una comprobación equivalente.
- Las listas de bloqueo se conservan localmente y se envían al iniciar sesión; la sincronización de esas listas con el perfil en la nube queda pendiente de la integración Firebase.

## Requisitos para activar el servicio
Antes de pruebas públicas hacen falta un backend desplegado, dominio/endpoint seguro, gestión de salas, verificación de identidad, infraestructura de voz con TURN/relay y pruebas reales entre dispositivos. Cualquier servicio pago requiere autorización previa.
