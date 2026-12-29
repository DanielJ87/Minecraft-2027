package com.minecraft2027.auth

import android.app.Activity
import android.util.Log
import androidx.credentials.CredentialManager
import androidx.credentials.CustomCredential
import androidx.credentials.GetCredentialRequest
import com.google.android.libraries.identity.googleid.GetGoogleIdOption
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import com.google.firebase.FirebaseApp
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.auth.GoogleAuthProvider
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import org.godotengine.godot.Dictionary
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.godot.plugin.UsedByGodot

class M2027GoogleAuthPlugin(godot: Godot) : GodotPlugin(godot) {
    companion object {
        private const val TAG = "M2027GoogleAuth"
    }

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    private var firebaseAuth: FirebaseAuth? = null
    private var credentialManager: CredentialManager? = null
    private var webClientId: String = ""
    private var initialized = false
    private var authListener: FirebaseAuth.AuthStateListener? = null

    override fun getPluginName(): String = "M2027GoogleAuth"

    override fun getPluginSignals(): Set<SignalInfo> = setOf(
        SignalInfo("auth_ready", Boolean::class.javaObjectType, String::class.java),
        SignalInfo("auth_success", Dictionary::class.java),
        SignalInfo("auth_failure", String::class.java),
        SignalInfo("auth_state_changed", Boolean::class.javaObjectType, Dictionary::class.java),
        SignalInfo("id_token_result", String::class.java),
        SignalInfo("id_token_error", String::class.java),
        SignalInfo("sign_out_complete")
    )

    @UsedByGodot
    fun initialize() {
        val act = activity
        if (act == null) {
            emitSignal("auth_ready", false, "Android activity unavailable")
            return
        }
        try {
            val app = FirebaseApp.initializeApp(act)
            if (app == null) {
                initialized = false
                emitSignal("auth_ready", false, "Falta google-services.json de Firebase")
                return
            }
            val clientRes = act.resources.getIdentifier("default_web_client_id", "string", act.packageName)
            if (clientRes == 0) {
                initialized = false
                emitSignal("auth_ready", false, "Falta configurar el cliente OAuth web en Firebase")
                return
            }
            webClientId = act.getString(clientRes)
            if (webClientId.isBlank()) {
                initialized = false
                emitSignal("auth_ready", false, "El cliente OAuth web está vacío")
                return
            }
            firebaseAuth = FirebaseAuth.getInstance(app)
            credentialManager = CredentialManager.create(act)
            initialized = true
            addAuthStateListener()
            emitSignal("auth_ready", true, "Firebase listo")
            Log.i(TAG, "Firebase Authentication initialized")
        } catch (e: Exception) {
            initialized = false
            emitSignal("auth_ready", false, e.message ?: "No se pudo inicializar Firebase")
            Log.e(TAG, "Initialization failed", e)
        }
    }

    @UsedByGodot
    fun isInitialized(): Boolean = initialized

    @UsedByGodot
    fun isSignedIn(): Boolean = firebaseAuth?.currentUser != null

    @UsedByGodot
    fun getCurrentUser(): Dictionary {
        val result = Dictionary()
        val user = firebaseAuth?.currentUser
        if (user == null) {
            result["signed_in"] = false
            return result
        }
        result["signed_in"] = true
        result["uid"] = user.uid
        result["name"] = user.displayName ?: ""
        result["email"] = user.email ?: ""
        result["photo_url"] = user.photoUrl?.toString() ?: ""
        result["is_anonymous"] = user.isAnonymous
        return result
    }

    @UsedByGodot
    fun signInWithGoogle() {
        if (!initialized) {
            emitSignal("auth_failure", "Firebase todavía no está configurado")
            return
        }
        val act = activity
        val cm = credentialManager
        if (act == null || cm == null) {
            emitSignal("auth_failure", "No se pudo abrir el acceso de Google")
            return
        }
        scope.launch {
            try {
                val googleOption = GetGoogleIdOption.Builder()
                    .setFilterByAuthorizedAccounts(false)
                    .setServerClientId(webClientId)
                    .setAutoSelectEnabled(false)
                    .build()
                val request = GetCredentialRequest.Builder()
                    .addCredentialOption(googleOption)
                    .build()
                val response = cm.getCredential(act, request)
                val credential = response.credential
                if (credential !is CustomCredential ||
                    credential.type != GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL) {
                    emitSignal("auth_failure", "Google devolvió un tipo de credencial no compatible")
                    return@launch
                }
                val googleCredential = GoogleIdTokenCredential.createFrom(credential.data)
                val firebaseCredential = GoogleAuthProvider.getCredential(googleCredential.idToken, null)
                firebaseAuth?.signInWithCredential(firebaseCredential)
                    ?.addOnSuccessListener {
                        emitSignal("auth_success", getCurrentUser())
                    }
                    ?.addOnFailureListener { error ->
                        emitSignal("auth_failure", error.message ?: "Firebase rechazó la cuenta Google")
                    }
            } catch (e: Exception) {
                Log.w(TAG, "Google sign-in cancelled or failed", e)
                emitSignal("auth_failure", e.message ?: "No se pudo iniciar sesión con Google")
            }
        }
    }

    @UsedByGodot
    fun addAuthStateListener() {
        val auth = firebaseAuth ?: return
        if (authListener != null) return
        authListener = FirebaseAuth.AuthStateListener { current ->
            emitSignal("auth_state_changed", current.currentUser != null, getCurrentUser())
        }
        auth.addAuthStateListener(authListener!!)
    }

    @UsedByGodot
    fun getIdToken(forceRefresh: Boolean) {
        val user = firebaseAuth?.currentUser
        if (user == null) {
            emitSignal("id_token_error", "No hay una cuenta autenticada")
            return
        }
        user.getIdToken(forceRefresh)
            .addOnSuccessListener { result ->
                val token = result.token
                if (token.isNullOrBlank()) emitSignal("id_token_error", "Firebase devolvió un token vacío")
                else emitSignal("id_token_result", token)
            }
            .addOnFailureListener { error ->
                emitSignal("id_token_error", error.message ?: "No se pudo obtener el token")
            }
    }

    @UsedByGodot
    fun signOut() {
        firebaseAuth?.signOut()
        scope.launch {
            try {
                credentialManager?.clearCredentialState(
                    androidx.credentials.ClearCredentialStateRequest()
                )
            } catch (e: Exception) {
                Log.w(TAG, "Credential state cleanup failed", e)
            }
            emitSignal("sign_out_complete")
        }
    }
}
