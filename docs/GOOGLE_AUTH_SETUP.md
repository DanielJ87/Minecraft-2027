# MINECRAFT-2027 — Configuración del acceso con Google

## Integración añadida

- Pantalla principal con botón de inicio/cierre de sesión Google.
- En Android, JUGAR permanece bloqueado hasta que Firebase confirme una sesión válida.
- Android Credential Manager obtiene la credencial Google; Firebase Authentication valida la cuenta.
- Firebase conserva la sesión en el dispositivo. El juego no almacena contraseñas.
- El puente nativo expone UID, nombre, correo e ID token de Firebase para los siguientes servicios del juego.
- El acceso no está habilitado en PC en esta etapa; el modo local de PC sigue disponible.

## Identificador Android

Registrar la aplicación Android en Firebase con este identificador exacto:

com.danielj87.mundosdebloques2027

No cambiar el identificador del preset después de configurar OAuth, salvo que también se registre la nueva aplicación Android en Firebase.

## Pasos que debe completar el propietario en Firebase/Google

1. Abrir https://console.firebase.google.com/ e iniciar sesión con la cuenta propietaria del juego.
2. Crear un proyecto llamado MINECRAFT-2027 o seleccionar el proyecto Firebase que se usará para producción.
3. En Project settings, agregar una aplicación Android con el identificador indicado arriba.
4. Registrar las huellas SHA-1 y SHA-256 de la clave de firma que se usará para compilar e instalar la APK. Para pruebas se puede registrar la clave debug; para publicar se debe registrar también la clave release definitiva.
5. En Authentication → Sign-in method, activar Google y guardar los cambios.
6. Descargar el google-services.json actualizado correspondiente a esa aplicación Android.
7. En el repositorio GitHub, abrir Settings → Secrets and variables → Actions → New repository secret.
8. Crear el secreto FIREBASE_GOOGLE_SERVICES_JSON y pegar el contenido completo del archivo google-services.json como valor. No pegarlo en un issue, commit, archivo público ni conversación.
9. Volver a ejecutar el workflow Android export. El workflow coloca el archivo solo en el entorno de compilación y no lo sube al repositorio.

## Clave de firma y huellas SHA

Google OAuth valida el nombre del paquete y la huella SHA de la clave con la que se firmó la APK. Una clave distinta produce una huella distinta. No se debe usar una clave debug efímera del runner de CI para la APK final. Antes de probar el acceso Google, registrar la huella de la misma clave usada para firmar la APK instalada en el teléfono.

No subir keystores privados, contraseñas de firma ni claves de cuenta de servicio a GitHub. Si se configura firma release en CI, guardar el keystore codificado y su contraseña únicamente en GitHub Actions Secrets.

## Estado y límites

La integración de código está preparada, pero el inicio de sesión real no puede completarse hasta que el propietario cree/configure Firebase, active el proveedor Google, registre las huellas SHA y agregue el secreto FIREBASE_GOOGLE_SERVICES_JSON. Sin esos pasos el botón mostrará que falta configuración y el acceso Android seguirá bloqueado; no se simulará un inicio de sesión.

La sesión persistente de Firebase Authentication está incluida en el puente. La creación del documento de perfil en Firestore, la sincronización de mundos y la recuperación del progreso entre teléfonos son la siguiente etapa y requieren configurar Firestore y sus reglas de seguridad por UID.

## Referencias oficiales

- Firebase Google Sign-In: https://firebase.google.com/docs/auth/android/google-signin
- Godot Android plugins 4.3: https://docs.godotengine.org/en/4.3/tutorials/platform/android/android_plugin.html
- Godot Android Gradle builds: https://docs.godotengine.org/en/4.3/tutorials/export/android_gradle_build.html
