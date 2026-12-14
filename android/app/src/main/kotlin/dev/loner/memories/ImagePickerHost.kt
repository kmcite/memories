package dev.loner.memories

import android.content.Intent
import android.net.Uri
import android.provider.MediaStore
import android.provider.OpenableColumns
import androidx.core.content.FileProvider
import androidx.fragment.app.FragmentActivity
import java.io.File
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlinx.coroutines.CancellableContinuation
import kotlinx.coroutines.suspendCancellableCoroutine

class ImagePickerHost(private val activity: FragmentActivity) : ImagePickerApi {
  companion object {
    private const val REQUEST_GALLERY = 1
    private const val REQUEST_CAMERA = 2
  }

  private var pending: PendingPick? = null
  private var cameraFile: File? = null

  private data class PendingPick(
    val continuation: CancellableContinuation<List<PickedImage>>,
  )

  override suspend fun pickImages(
    source: ImageSource,
    allowMultiple: Boolean,
  ): List<PickedImage> {
    if (pending != null) throw IllegalStateException("Image picker is busy")
    return suspendCancellableCoroutine { continuation ->
      val pick = PendingPick(continuation)
      pending = pick
      continuation.invokeOnCancellation {
        if (pending === pick) {
          pending = null
          cameraFile = null
        }
      }
      try {
        when (source) {
          ImageSource.GALLERY -> launchGallery(allowMultiple)
          ImageSource.CAMERA -> launchCamera()
        }
      } catch (error: Throwable) {
        pending = null
        cameraFile = null
        continuation.resumeWithException(error)
      }
    }
  }

  fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
    when (requestCode) {
      REQUEST_GALLERY -> {
        onGalleryResult(resultCode, data)
        return true
      }
      REQUEST_CAMERA -> {
        onCameraResult(resultCode)
        return true
      }
    }
    return false
  }

  private fun launchGallery(allowMultiple: Boolean) {
    val intent =
      Intent(Intent.ACTION_GET_CONTENT).apply {
        type = "image/*"
        putExtra(Intent.EXTRA_ALLOW_MULTIPLE, allowMultiple)
        addCategory(Intent.CATEGORY_OPENABLE)
      }
    activity.startActivityForResult(
      Intent.createChooser(intent, "Select photos"),
      REQUEST_GALLERY,
    )
  }

  private fun launchCamera() {
    val file = File.createTempFile("memory_photo_", ".jpg", activity.cacheDir)
    cameraFile = file
    val uri =
      FileProvider.getUriForFile(
        activity,
        "${activity.packageName}.fileprovider",
        file,
      )
    val intent =
      Intent(MediaStore.ACTION_IMAGE_CAPTURE)
        .putExtra(MediaStore.EXTRA_OUTPUT, uri)
        .addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
    activity.startActivityForResult(intent, REQUEST_CAMERA)
  }

  private fun onGalleryResult(resultCode: Int, data: Intent?) {
    val pick = pending ?: return
    pending = null
    if (resultCode != FragmentActivity.RESULT_OK) {
      pick.continuation.resume(emptyList())
      return
    }
    try {
      pick.continuation.resume(collectUris(data).mapNotNull { readUri(it) })
    } catch (error: Throwable) {
      pick.continuation.resumeWithException(error)
    }
  }

  private fun onCameraResult(resultCode: Int) {
    val pick = pending ?: return
    pending = null
    val file = cameraFile
    cameraFile = null
    if (resultCode != FragmentActivity.RESULT_OK || file == null || !file.exists()) {
      pick.continuation.resume(emptyList())
      return
    }
    try {
      pick.continuation.resume(listOf(PickedImage(file.name, file.readBytes())))
    } catch (error: Throwable) {
      pick.continuation.resumeWithException(error)
    }
  }

  private fun collectUris(data: Intent?): List<Uri> {
    if (data == null) return emptyList()
    val clip = data.clipData
    if (clip != null) {
      return (0 until clip.itemCount).mapNotNull { clip.getItemAt(it).uri }
    }
    return listOfNotNull(data.data)
  }

  private fun readUri(uri: Uri): PickedImage? {
    val bytes = activity.contentResolver.openInputStream(uri)?.use { it.readBytes() }
      ?: return null
    return PickedImage(displayName(uri), bytes)
  }

  private fun displayName(uri: Uri): String {
    activity.contentResolver
      .query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
      ?.use { cursor ->
        if (cursor.moveToFirst()) {
          val name = cursor.getString(0)
          if (!name.isNullOrEmpty()) return name
        }
      }
    return uri.lastPathSegment ?: "image.jpg"
  }
}