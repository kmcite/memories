package dev.loner.memories

import android.content.Context
import dev.loner.memories.preferences.PreferencesApi
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

class PreferencesHost(context: Context) : PreferencesApi {
  private val prefs = MemoriesPreferencesStore.open(context)

  override suspend fun get(key: String): String? =
    withContext(Dispatchers.IO) { prefs.getString(key, null) }

  override suspend fun set(key: String, value: String) = withContext(Dispatchers.IO) {
    prefs.edit().putString(key, value).apply()
  }

  override suspend fun remove(key: String) = withContext(Dispatchers.IO) {
    prefs.edit().remove(key).apply()
  }

  override suspend fun containsKey(key: String): Boolean =
    withContext(Dispatchers.IO) { prefs.contains(key) }
}