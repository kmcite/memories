package dev.loner.memories

import android.content.Context
import android.content.SharedPreferences

object MemoriesPreferencesStore {
  private const val PREFS_NAME = "memories_preferences"

  fun open(context: Context): SharedPreferences =
    context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
}