package dev.kutluhangil.kirakanit.ui

import android.content.Context
import android.graphics.Bitmap
import android.graphics.ImageDecoder
import android.net.Uri
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream

/**
 * The bytes of a chosen picture. A JPEG stays exactly as it is, so its fingerprint matches the original file;
 * other formats (HEIC, PNG, WebP) become a JPEG because the server and the PDF accept only that.
 */
suspend fun Context.readJpeg(uri: Uri): ByteArray? = withContext(Dispatchers.IO) {
    runCatching {
        val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() } ?: return@runCatching null
        if (bytes.size > 3 && bytes[0] == 0xFF.toByte() && bytes[1] == 0xD8.toByte()) return@runCatching bytes
        val bitmap = ImageDecoder.decodeBitmap(ImageDecoder.createSource(java.nio.ByteBuffer.wrap(bytes))) { decoder, _, _ ->
            decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
        }
        ByteArrayOutputStream().also { bitmap.compress(Bitmap.CompressFormat.JPEG, 92, it) }.toByteArray()
    }.getOrNull()
}
