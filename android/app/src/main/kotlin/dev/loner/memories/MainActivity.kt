package dev.loner.memories

import android.content.Intent
import dev.loner.memories.biometric.BiometricLockApi
import dev.loner.memories.database.DatabaseApi
import dev.loner.memories.preferences.PreferencesApi
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterFragmentActivity() {
  private lateinit var imagePickerHost: ImagePickerHost

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    val messenger = flutterEngine.dartExecutor.binaryMessenger
    val appContext = applicationContext
    imagePickerHost = ImagePickerHost(this)
    ImagePickerApi.setUp(messenger, imagePickerHost)
    DatabaseApi.setUp(messenger, DatabaseHost(appContext))
    PreferencesApi.setUp(messenger, PreferencesHost(appContext))
    BiometricLockApi.setUp(messenger, BiometricHost(this, appContext))
  }

  override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
    if (::imagePickerHost.isInitialized &&
      imagePickerHost.onActivityResult(requestCode, resultCode, data)
    ) {
      return
    }
    super.onActivityResult(requestCode, resultCode, data)
  }
}