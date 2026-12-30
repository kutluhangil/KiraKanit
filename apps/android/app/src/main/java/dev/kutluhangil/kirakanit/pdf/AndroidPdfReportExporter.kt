package dev.kutluhangil.kirakanit.pdf

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import androidx.core.content.res.ResourcesCompat
import com.google.zxing.BarcodeFormat
import com.google.zxing.qrcode.QRCodeWriter
import dev.kutluhangil.kirakanit.R
import dev.kutluhangil.kirakanit.core.integrity.CaptureStep
import dev.kutluhangil.kirakanit.core.integrity.IntegrityEngine
import dev.kutluhangil.kirakanit.data.InspectionReport
import dev.kutluhangil.kirakanit.data.KiraKanitServerClient
import dev.kutluhangil.kirakanit.data.MediaRecord
import dev.kutluhangil.kirakanit.data.RoomRecord
import java.io.ByteArrayOutputStream
import java.io.File
import java.time.Instant

object AndroidPdfReportExporter {
    private const val PAGE_WIDTH = 595
    private const val PAGE_HEIGHT = 842
    private const val MARGIN = 44f

    fun exportFilename(report: InspectionReport, dateIso: String): String =
        IntegrityEngine.buildPdfFilename(report.city, dateIso, report.kind, report.version)

    fun generatePdfBytes(
        report: InspectionReport,
        context: Context? = null,
        mediaDir: File? = null
    ): ByteArray {
        val serifBold = context?.let { runCatching { ResourcesCompat.getFont(it, R.font.source_serif_4_700) }.getOrNull() }
            ?: Typeface.SERIF
        val bodyRegular = context?.let { runCatching { ResourcesCompat.getFont(it, R.font.inter_400) }.getOrNull() }
            ?: Typeface.SANS_SERIF
        val bodyBold = context?.let { runCatching { ResourcesCompat.getFont(it, R.font.inter_600) }.getOrNull() }
            ?: Typeface.DEFAULT_BOLD

        val navy = Color.rgb(29, 59, 110)
        val ink = Color.rgb(15, 27, 45)
        val muted = Color.rgb(85, 98, 116)
        val pending = Color.rgb(138, 75, 0)
        val pendingDot = Color.rgb(196, 106, 0)
        val surfaceBg = Color.rgb(244, 246, 249)

        val titlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = navy
            textSize = 24f
            typeface = serifBold
        }
        val h2Paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = navy
            textSize = 13.5f
            typeface = bodyBold
        }
        val bodyPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = ink
            textSize = 10.5f
            typeface = bodyRegular
        }
        val bodyBoldPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = ink
            textSize = 10.5f
            typeface = bodyBold
        }
        val mutedPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = muted
            textSize = 9.2f
            typeface = bodyRegular
        }
        val pendingPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = pending
            textSize = 9.2f
            typeface = bodyBold
        }
        val boxPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = surfaceBg
            style = Paint.Style.FILL
        }
        val damageFillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.argb(52, 196, 106, 0)
            style = Paint.Style.FILL
        }
        val damageStrokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = pendingDot
            style = Paint.Style.STROKE
            strokeWidth = 2.4f
        }

        val verifySegment = if (report.id == "demo-kadikoy-giris") "demo" else report.manifestSha256
        val verifyUrl = "${KiraKanitServerClient.DEFAULT_BASE_URL}/dogrula/$verifySegment"

        val doc = PdfDocument()
        var pageNumber = 1

        // Page 1: Cover, QR, Turkey details, parties, meters, fixtures, rooms summary
        var page = doc.startPage(PdfDocument.PageInfo.Builder(PAGE_WIDTH, PAGE_HEIGHT, pageNumber++).create())
        var canvas = page.canvas
        var y = 60f

        canvas.drawText("KiraKanıt", MARGIN, y, titlePaint)
        y += 20f
        canvas.drawText("${report.kind.labelTr} · Sürüm ${report.version} · ${report.dateDisplay}", MARGIN, y, mutedPaint)
        y += 26f
        canvas.drawText(report.propertyLabel, MARGIN, y, h2Paint.apply { textSize = 18f })
        h2Paint.textSize = 13.5f
        y += 16f
        canvas.drawText("Adres: ${report.addressText} ${report.floorUnit}".trim(), MARGIN, y, bodyPaint)
        y += 14f
        canvas.drawText("İl: ${report.city} · Toplam anahtar: ${report.keyCount} · Durum: ${report.status.labelTr}", MARGIN, y, mutedPaint)

        // Verification QR top-right
        val qrBmp = generateQrBitmap(verifyUrl, 160)
        if (qrBmp != null) {
            val qrRect = RectF(PAGE_WIDTH - MARGIN - 80f, 38f, PAGE_WIDTH - MARGIN, 118f)
            canvas.drawBitmap(qrBmp, Rect(0, 0, qrBmp.width, qrBmp.height), qrRect, null)
            canvas.drawText("Doğrulama QR", PAGE_WIDTH - MARGIN - 74f, 130f, mutedPaint)
            qrBmp.recycle()
        }

        y += 24f
        if (report.parties.isNotEmpty()) {
            canvas.drawText("Taraflar", MARGIN, y, h2Paint)
            y += 15f
            report.parties.forEach { p ->
                canvas.drawText("• ${p.name} (${p.role.labelTr})", MARGIN + 8f, y, bodyPaint)
                y += 14f
            }
            y += 8f
        }

        val trLines = report.turkeyDetails.pdfSummaryLines()
        if (trLines.isNotEmpty()) {
            canvas.drawText("Teslim, Boya, Anahtar ve Depozito Özeti", MARGIN, y, h2Paint)
            y += 15f
            trLines.forEach { line ->
                if (y < PAGE_HEIGHT - 220f) {
                    canvas.drawText("• $line".take(96), MARGIN + 8f, y, bodyPaint)
                    y += 14f
                }
            }
            y += 8f
        }

        canvas.drawText("Sayaç Endeksleri ve Tesisatlar", MARGIN, y, h2Paint)
        y += 15f
        report.meters.forEach { m ->
            val v = if (m.value.isBlank()) "Girilmedi" else "${m.value} ${m.kind.unit}"
            val sub = if (m.subscriberNo.isBlank()) "" else " · Tesisat: ${m.subscriberNo}"
            canvas.drawText("• ${m.kind.labelTr}: $v$sub", MARGIN + 8f, y, bodyPaint)
            y += 14f
        }
        y += 8f

        if (report.fixtures.isNotEmpty() && y < PAGE_HEIGHT - 160f) {
            canvas.drawText("Demirbaşlar", MARGIN, y, h2Paint)
            y += 15f
            report.fixtures.take(6).forEach { fx ->
                if (y < PAGE_HEIGHT - 120f) {
                    canvas.drawText("• $fx", MARGIN + 8f, y, bodyPaint)
                    y += 14f
                }
            }
            y += 8f
        }

        if (y < PAGE_HEIGHT - 110f) {
            canvas.drawText("Oda Özeti (${report.completedRoomCount}/${report.totalRoomCount} tamamlandı)", MARGIN, y, h2Paint)
            y += 15f
            report.rooms.forEach { room ->
                if (y < PAGE_HEIGHT - 44f) {
                    canvas.drawText(
                        "• ${room.name}: ${room.photoCount} fotoğraf · ${room.noteCount} hasar notu",
                        MARGIN + 8f,
                        y,
                        bodyPaint
                    )
                    y += 13f
                }
            }
        }
        doc.finishPage(page)

        // Room Photo Grid Pages (6 photos per page, 2x3) with damage circle overlays
        data class PhotoEntry(val room: RoomRecord, val media: MediaRecord)
        val allPhotos = report.rooms.flatMap { rm -> rm.media.map { PhotoEntry(rm, it) } }
        val perPage = 6
        val colWidth = (PAGE_WIDTH - MARGIN * 2 - 16f) / 2f
        val photoHeight = 148f
        val rowHeight = 228f

        var idx = 0
        while (idx < allPhotos.size) {
            page = doc.startPage(PdfDocument.PageInfo.Builder(PAGE_WIDTH, PAGE_HEIGHT, pageNumber++).create())
            canvas = page.canvas
            canvas.drawText("Oda Fotoğrafları ve Hasar Notları", MARGIN, 48f, h2Paint)

            val slice = allPhotos.subList(idx, minOf(idx + perPage, allPhotos.size))
            slice.forEachIndexed { localIdx, entry ->
                val col = localIdx % 2
                val row = localIdx / 2
                val left = MARGIN + col * (colWidth + 16f)
                val top = 68f + row * rowHeight
                val imgRect = RectF(left, top, left + colWidth, top + photoHeight)

                canvas.drawRoundRect(imgRect, 8f, 8f, boxPaint)
                val bmp = loadScaledBitmap(mediaDir, entry.media, 480, 360)
                if (bmp != null) {
                    canvas.drawBitmap(bmp, Rect(0, 0, bmp.width, bmp.height), imgRect, null)
                    bmp.recycle()
                } else {
                    canvas.drawText(
                        "${entry.room.name} · ${stepLabel(entry.media.stepKey)}",
                        left + 10f,
                        top + photoHeight / 2f,
                        mutedPaint
                    )
                }

                // Draw normalized damage circles directly over the photo
                val damages = entry.room.damages.filter { it.mediaId == entry.media.id }
                if (damages.isNotEmpty()) {
                    canvas.save()
                    canvas.clipRect(imgRect)
                    damages.forEach { dmg ->
                        val (cx, cy, r) = dmg.circle.project(imgRect.width().toDouble(), imgRect.height().toDouble())
                        canvas.drawCircle(imgRect.left + cx.toFloat(), imgRect.top + cy.toFloat(), r.toFloat(), damageFillPaint)
                        canvas.drawCircle(imgRect.left + cx.toFloat(), imgRect.top + cy.toFloat(), r.toFloat(), damageStrokePaint)
                    }
                    canvas.restore()
                }

                var captionY = top + photoHeight + 14f
                canvas.drawText("${entry.room.name} · ${stepLabel(entry.media.stepKey)}", left, captionY, bodyBoldPaint)
                captionY += 13f
                canvas.drawText("SHA-256: #${entry.media.sha256.take(16)}", left, captionY, mutedPaint)
                captionY += 13f
                damages.take(2).forEach { dmg ->
                    val prefix = if (dmg.existedAtMoveIn) "[Girişte vardı] " else ""
                    canvas.drawText("• $prefix${dmg.note}".take(42), left, captionY, pendingPaint)
                    captionY += 12f
                }
            }
            doc.finishPage(page)
            idx += perPage
        }

        // Final Page: Integrity Appendix, Clock Drift, Approvals, Verification Link & Wet Signature
        page = doc.startPage(PdfDocument.PageInfo.Builder(PAGE_WIDTH, PAGE_HEIGHT, pageNumber).create())
        canvas = page.canvas
        y = 64f
        canvas.drawText("Bütünlük, Parmak İzi ve Onay Eki", MARGIN, y, titlePaint.apply { textSize = 20f })
        y += 26f
        canvas.drawText("Manifest SHA-256:", MARGIN, y, bodyBoldPaint)
        y += 14f
        canvas.drawText(report.manifestSha256, MARGIN, y, mutedPaint)
        y += 16f
        canvas.drawText("Bağımsız doğrulama: $verifyUrl", MARGIN, y, bodyPaint)
        y += 22f

        val maxDrift = computeMaxDriftSeconds(report)
        if (maxDrift > 300) {
            val mins = maxOf(1, maxDrift / 60)
            canvas.drawText(
                "Uyarı: Cihaz saati ile sunucu alış zamanı arasında $mins dk fark tespit edildi; sunucu zamanı esastır.",
                MARGIN,
                y,
                pendingPaint
            )
            y += 20f
        }

        canvas.drawText("Onay Kayıtları", MARGIN, y, h2Paint)
        y += 16f
        if (report.approvals.isEmpty()) {
            canvas.drawText("Durum: ${report.status.labelTr}", MARGIN + 8f, y, bodyPaint)
            y += 18f
        } else {
            report.approvals.forEach { a ->
                val label = if (a.decision == "approved") "Onaylandı" else "İtiraz var"
                canvas.drawText("• ${a.partyName} · $label · ${a.verifiedEmail} · IP ${a.ipPrefix}", MARGIN + 8f, y, bodyPaint)
                y += 15f
                if (!a.note.isNullOrBlank()) {
                    canvas.drawText("  Not: ${a.note}", MARGIN + 12f, y, pendingPaint)
                    y += 15f
                }
            }
            y += 10f
        }

        canvas.drawText("Hukuki Sınır ve Mevzuat Hatırlatması", MARGIN, y, h2Paint)
        y += 16f
        val disclaimerLines = listOf(
            "Bu belge, tarafların taşınmazın belirtilen tarihteki fiilî durumunu karşılıklı bilgiyle kayda geçirmesi amacıyla üretilmiştir.",
            "Hukuki görüş, noter tasdiki veya 5070 sayılı Kanun kapsamında nitelikli elektronik imza/zaman damgası değildir;",
            "HMK md. 199 kapsamında takdiri delil olarak değerlendirilebilecek, SHA-256 parmak izli tarihli durum kaydıdır.",
            "Olağan yıpranmadan kiracı sorumlu değildir (TBK md. 334); tahliyede eksiklikler hemen yazılı bildirilmelidir (TBK md. 335)."
        )
        disclaimerLines.forEach { line ->
            canvas.drawText(line, MARGIN, y, mutedPaint)
            y += 14f
        }

        y += 22f
        canvas.drawText("İsteğe Bağlı Islak İmza (HMK md. 205/1)", MARGIN, y, h2Paint)
        y += 22f
        canvas.drawText("Kiracı Ad Soyad / İmza: ________________________     Tarih: ___/___/20__", MARGIN, y, bodyPaint)
        y += 24f
        canvas.drawText("Kiraya Veren / Yetkili Ad Soyad / İmza: ________________________", MARGIN, y, bodyPaint)

        doc.finishPage(page)
        val out = ByteArrayOutputStream()
        doc.writeTo(out)
        doc.close()
        return out.toByteArray()
    }

    private fun generateQrBitmap(content: String, sizePx: Int): Bitmap? = runCatching {
        val matrix = QRCodeWriter().encode(content, BarcodeFormat.QR_CODE, sizePx, sizePx)
        val bmp = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
        for (x in 0 until sizePx) {
            for (y in 0 until sizePx) {
                bmp.setPixel(x, y, if (matrix[x, y]) Color.rgb(15, 27, 45) else Color.WHITE)
            }
        }
        bmp
    }.getOrNull()

    private fun stepLabel(key: String): String =
        CaptureStep.standardSteps.firstOrNull { it.key == key }?.titleTr ?: key

    private fun loadScaledBitmap(mediaDir: File?, media: MediaRecord, reqW: Int, reqH: Int): Bitmap? {
        if (mediaDir == null || media.kind == "video") return null
        val file = File(mediaDir, "${media.id}.jpg")
        if (!file.exists()) return null
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(file.absolutePath, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
        var sample = 1
        while (bounds.outWidth / sample > reqW * 2 || bounds.outHeight / sample > reqH * 2) {
            sample *= 2
        }
        val opts = BitmapFactory.Options().apply { inSampleSize = sample }
        return runCatching { BitmapFactory.decodeFile(file.absolutePath, opts) }.getOrNull()
    }

    private fun computeMaxDriftSeconds(report: InspectionReport): Int {
        var maxDrift = 0
        report.rooms.forEach { rm ->
            rm.media.forEach { m ->
                val srvIso = m.receivedAtServerIsoUtc ?: return@forEach
                val dev = runCatching { Instant.parse(m.capturedAtIsoUtc).epochSecond }.getOrNull() ?: return@forEach
                val srv = runCatching { Instant.parse(srvIso).epochSecond }.getOrNull() ?: return@forEach
                val drift = IntegrityEngine.evaluateClockDrift(dev, srv)
                if (drift.warning) {
                    maxDrift = maxOf(maxDrift, drift.absDriftSeconds.toInt())
                }
            }
        }
        return maxDrift
    }
}
