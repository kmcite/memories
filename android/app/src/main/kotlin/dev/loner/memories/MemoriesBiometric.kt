package dev.loner.memories

import android.content.Context
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import androidx.fragment.app.FragmentActivity
import dev.loner.memories.biometric.BiometricLockStatus
import kotlin.coroutines.resume
import kotlinx.coroutines.suspendCancellableCoroutine

object MemoriesBiometric {
  fun getStatus(context: Context): BiometricLockStatus {
    val manager = BiometricManager.from(context)
    val combined = BiometricManager.Authenticators.BIOMETRIC_STRONG or
      BiometricManager.Authenticators.BIOMETRIC_WEAK or
      BiometricManager.Authenticators.DEVICE_CREDENTIAL
    return when (manager.canAuthenticate(combined)) {
      BiometricManager.BIOMETRIC_SUCCESS ->
        BiometricLockStatus(isSupported = true, isEnrolled = true)
      BiometricManager.BIOMETRIC_ERROR_NONE_ENROLLED ->
        BiometricLockStatus(isSupported = true, isEnrolled = false)
      BiometricManager.BIOMETRIC_ERROR_NO_HARDWARE,
      BiometricManager.BIOMETRIC_ERROR_HW_UNAVAILABLE,
      BiometricManager.BIOMETRIC_ERROR_SECURITY_UPDATE_REQUIRED,
      BiometricManager.BIOMETRIC_ERROR_UNSUPPORTED,
      -> BiometricLockStatus(isSupported = false, isEnrolled = false)
      else -> BiometricLockStatus(isSupported = false, isEnrolled = false)
    }
  }

  suspend fun authenticate(activity: FragmentActivity, reason: String): Boolean {
    val status = getStatus(activity)
    if (!status.isSupported || !status.isEnrolled) return false

    val allowed = BiometricManager.Authenticators.BIOMETRIC_STRONG or
      BiometricManager.Authenticators.BIOMETRIC_WEAK or
      BiometricManager.Authenticators.DEVICE_CREDENTIAL

    val promptInfo = BiometricPrompt.PromptInfo.Builder()
      .setTitle("Unlock Memories")
      .setSubtitle(reason)
      .setAllowedAuthenticators(allowed)
      .build()

    return suspendCancellableCoroutine { continuation ->
      val executor = ContextCompat.getMainExecutor(activity)
      val prompt = BiometricPrompt(
        activity,
        executor,
        object : BiometricPrompt.AuthenticationCallback() {
          override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
            if (continuation.isActive) continuation.resume(true)
          }

          override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
            if (continuation.isActive) continuation.resume(false)
          }

          override fun onAuthenticationFailed() {
            // Keep the prompt open for another attempt.
          }
        },
      )
      continuation.invokeOnCancellation { prompt.cancelAuthentication() }
      prompt.authenticate(promptInfo)
    }
  }
}