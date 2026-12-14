package dev.loner.memories

import android.content.Context
import androidx.fragment.app.FragmentActivity
import dev.loner.memories.biometric.BiometricLockApi
import dev.loner.memories.biometric.BiometricLockStatus
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

class BiometricHost(
  private val activity: FragmentActivity,
  private val context: Context,
) : BiometricLockApi {

  override suspend fun getStatus(): BiometricLockStatus =
    withContext(Dispatchers.Main) {
      MemoriesBiometric.getStatus(context)
    }

  override suspend fun authenticate(reason: String): Boolean =
    withContext(Dispatchers.Main) {
      MemoriesBiometric.authenticate(activity, reason)
    }
}