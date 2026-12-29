# MINECRAFT-2027 native Google/Firebase authentication bridge

This Android library is built against the Godot 4.3 Android plugin API. It uses Android Credential Manager to obtain a Google ID token and Firebase Authentication to exchange it for a Firebase user session.

Firebase Authentication persists the signed-in user locally between app launches. The bridge exposes the Firebase UID and an ID token for authenticated game services. It never requests or stores a Google password.

The app must be registered in Firebase with package ID: com.danielj87.mundosdebloques2027

Google must be enabled as a Firebase Authentication provider. The Android app's signing certificate SHA-1/SHA-256 must be registered. The generated google-services.json must be copied into game/android/build/google-services.json before Android export.

Do not commit google-services.json, service-account keys, or signing private keys to the public repository. The Firebase client configuration can be supplied to CI as the GitHub Actions secret FIREBASE_GOOGLE_SERVICES_JSON.

The CI build creates M2027GoogleAuth-release.aar and copies it into the Godot add-on folder before exporting the APK.
