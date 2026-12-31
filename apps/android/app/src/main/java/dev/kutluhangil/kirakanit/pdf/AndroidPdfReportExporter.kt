package dev.kutluhangil.kirakanit.pdf

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.drawscope.CanvasDrawScope
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.LayoutDirection
import com.google.zxing.BarcodeFormat
import com.google.zxing.EncodeHintType
import com.google.zxing.qrcode.QRCodeWriter
import com.google.zxing.qrcode.decoder.ErrorCorrectionLevel
import dev.kutluhangil.kirakanit.R
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitLightColors
import dev.kutluhangil.kirakanit.core.integrity.CaptureStep
import dev.kutluhangil.kirakanit.core.integrity.IntegrityEngine
import dev.kutluhangil.kirakanit.data.InspectionReport
import dev.kutluhangil.kirakanit.data.MediaRecord
import dev.kutluhangil.kirakanit.data.ReportRepository
import dev.kutluhangil.kirakanit.data.RoomRecord
import dev.kutluhangil.kirakanit.ui.Photos
import dev.kutluhangil.kirakanit.ui.drawSamplePhoto
import java.io.File
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.min

/**
 * The Turkish PDF of a report. Same pages as the iOS `PdfReportGenerator`; the text stays Turkish in every
 * interface language because the document is used in Türkiye.
 */
object AndroidPdfReportExporter {
    fun exportFilename(report: InspectionReport, dateIso: String): String =
        IntegrityEngine.buildPdfFilename(report.city, dateIso, report.kind, report.version)

    /** Call away from the main thread. */
    fun export(context: Context, report: InspectionReport, repository: ReportRepository, baseUrl: String): File {
        val date = (report.createdAt ?: Instant.now()).atZone(ZoneId.systemDefault()).toLocalDate()
        val folder = File(context.cacheDir, "pdf").apply {
            deleteRecursively()
            mkdirs()
        }
        val file = File(folder, exportFilename(report, date.toString()))
        val document = PdfDocument()
        try {
            ReportPdf(context, document, report, repository, baseUrl).draw()
            file.outputStream().buffered().use(document::writeTo)
        } finally {
            document.close()
        }
        return file
    }
}

private class Shot(val room: RoomRecord, val media: MediaRecord) {
    val step = CaptureStep.standardSteps.firstOrNull { it.key == media.stepKey }?.titleTr ?: media.stepKey
    val damages = room.damages.filter { it.mediaId == media.id }
    val hash = media.sha256.take(16)
}

private class ReportPdf(
    context: Context,
    private val document: PdfDocument,
    private val report: InspectionReport,
    private val repository: ReportRepository,
    private val baseUrl: String
) {
    private val regular: Typeface = context.resources.getFont(R.font.red_hat_display_500)
    private val bold: Typeface = context.resources.getFont(R.font.red_hat_display_700)
    private val ink = Color.rgb(18, 49, 43)
    private val muted = Color.rgb(59, 90, 83)
    private val pending = Color.rgb(158, 44, 15)
    private val dot = Color.rgb(207, 61, 25)
    private val panel = Color.rgb(237, 244, 242)

    private val shots = report.rooms.flatMap { room -> room.media.map { Shot(room, it) } }
    private val manifest = report.manifestSha256.ifEmpty { report.computeManifestSha256() }
    private val verifyUrl = "$baseUrl/dogrula/${if (report.isDemo) "demo" else manifest}"
    private val times = DateTimeFormatter.ofPattern("dd.MM.yyyy HH:mm", IntegrityEngine.turkishLocale).withZone(ZoneId.systemDefault())
    private val dates = DateTimeFormatter.ofPattern("d MMMM yyyy", IntegrityEngine.turkishLocale).withZone(ZoneId.systemDefault())

    private var number = 0
    private lateinit var page: PdfDocument.Page
    private val canvas: Canvas get() = page.canvas

    private fun open() {
        page = document.startPage(PdfDocument.PageInfo.Builder(WIDTH, HEIGHT, ++number).create())
    }

    private fun close() = document.finishPage(page)

    private fun time(iso: String) = runCatching { times.format(Instant.parse(iso)) }.getOrDefault(iso)

    private fun paint(size: Float, isBold: Boolean, color: Int) = TextPaint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG or Paint.LINEAR_TEXT_FLAG).apply {
        textSize = size
        typeface = if (isBold) bold else regular
        this.color = color
    }

    /** One line; [y] is the baseline from the top of the page. */
    private fun text(text: String, x: Float, y: Float, size: Float, isBold: Boolean = false, color: Int = ink) =
        canvas.drawText(text, x, y, paint(size, isBold, color))

    private fun layout(text: String, width: Float, size: Float, isBold: Boolean, color: Int, maxLines: Int = Int.MAX_VALUE): StaticLayout =
        StaticLayout.Builder.obtain(text, 0, text.length, paint(size, isBold, color), width.toInt())
            .setAlignment(Layout.Alignment.ALIGN_NORMAL)
            .setMaxLines(maxLines)
            .setEllipsize(if (maxLines == Int.MAX_VALUE) null else android.text.TextUtils.TruncateAt.END)
            .build()

    private fun StaticLayout.drawAt(x: Float, y: Float): Float {
        canvas.save()
        canvas.translate(x, y)
        draw(canvas)
        canvas.restore()
        return height.toFloat()
    }

    fun draw() {
        cover()
        photos()
        appendix()
    }

    private fun cover() {
        open()
        text("KiraKanıt", MARGIN, 68f, 28f, true)
        text("${report.kind.labelTr} · Sürüm ${report.version}", MARGIN, 92f, 12.5f, true, muted)
        var y = 106f + layout(report.propertyLabel, WIDTH - 190f, 20f, true, ink, 2).drawAt(MARGIN, 106f) + 4
        val address = "${report.addressText} ${report.floorUnit}".trim()
        if (address.isNotEmpty()) y += layout("Adres: $address", WIDTH - 190f, 10f, false, ink).drawAt(MARGIN, y) + 4
        val date = report.createdAt?.let(dates::format) ?: report.dateDisplay
        text("Tarih: $date · Toplam anahtar: ${report.keyCount}", MARGIN, y + 11, 10.5f, color = muted)

        qr(verifyUrl)?.let { canvas.drawBitmap(it, null, RectF(WIDTH - 124f, 54f, WIDTH - 44f, 134f), Paint()) }
        text("Doğrulama QR", WIDTH - 118f, 146f, 8f, true, muted)
        legalBox()

        // Sections flow onto as many pages as they need; nothing is dropped from the record.
        var cursor = max(y + 30, 172f)
        var bottom = HEIGHT - 170f
        fun breakPage() {
            close()
            open()
            cursor = 54f
            bottom = HEIGHT - 54f
        }
        fun section(title: String, lines: List<String>, color: Int = ink) {
            if (lines.isEmpty()) return
            if (cursor + 34 > bottom) breakPage()
            text(title, MARGIN, cursor + 12, 12.5f, true)
            cursor += 20
            for (line in lines) {
                val block = layout("• $line", WIDTH - 96f, 9.8f, false, color)
                if (cursor + block.height > bottom) breakPage()
                cursor += block.drawAt(MARGIN + 8, cursor) + 2.5f
            }
            cursor += 11
        }
        section("Taraflar", report.parties.map { "${it.name} (${it.role.labelTr})" })
        section("Teslim, Boya, Anahtar ve Depozito Özeti", report.turkeyDetails.pdfSummaryLines())
        section("Sayaç Endeksleri ve Tesisatlar", report.meters.map { meter ->
            val value = if (meter.value.isEmpty()) "Girilmedi" else "${meter.value} ${meter.kind.unit}"
            "${meter.kind.labelTr}: $value" + if (meter.subscriberNo.isEmpty()) "" else " · Tesisat: ${meter.subscriberNo}"
        })
        section("Demirbaşlar", report.fixtures)
        section("Hasar Listesi", report.rooms.flatMap { room ->
            room.damages.map { "${room.name}: ${it.note}, ${it.severity.labelTr}${if (it.existedAtMoveIn) KNOWN else ""}" }
        }, pending)
        section("Onay Kayıtları", report.approvals.map { item ->
            val origin = if (item.ipPrefix == ReportRepository.LOCAL_IP) "yerel cihaz" else "IP ${item.ipPrefix}"
            "${item.partyName} · ${decision(item.decision)} · ${time(item.decidedAtIsoUtc)} · ${item.verifiedEmail}, $origin" +
                (item.note?.let { " · Not: $it" } ?: "")
        })
        close()
    }

    private fun decision(value: String) = if (value == "approved") "Onaylandı" else "İtiraz var"

    private fun box(top: Float, bottom: Float) = canvas.drawRect(MARGIN, top, WIDTH - MARGIN, bottom, Paint().apply { color = panel })

    private fun legalBox() {
        box(HEIGHT - 150f, HEIGHT - 48f)
        text("Hukuki Sınır ve Bütünlük Notu", 56f, HEIGHT - 132f, 10.5f, true)
        text("Bu kayıt hukuki görüş, noter tasdiki veya 5070 sayılı nitelikli e-imza/zaman damgası", 56f, HEIGHT - 114f, 9f, color = muted)
        text("değildir; HMK md. 199 kapsamında takdiri delil olarak değerlendirilebilecek, SHA-256", 56f, HEIGHT - 100f, 9f, color = muted)
        text("parmak iziyle bütünlüğü doğrulanabilen tarihli bir durum kaydıdır (TBK md. 316, 334, 335).", 56f, HEIGHT - 86f, 9f, color = muted)
        text("Manifest SHA-256: $manifest", 56f, HEIGHT - 66f, 8f)
    }

    private fun photos() {
        // PdfDocument stores bitmaps without JPEG compression, so big reports use fewer pixels per photo.
        val pixels = if (shots.size > 60) 400 else 560
        shots.chunked(6).forEachIndexed { pageIndex, group ->
            open()
            val first = pageIndex * 6 + 1
            text("Oda Fotoğrafları ve Medya Kayıtları ($first–${first + group.size - 1} / ${shots.size})", MARGIN, 44f, 13f, true)
            group.forEachIndexed { slot, shot ->
                val x = MARGIN + (slot % 2) * (CELL_WIDTH + 15)
                val top = 66f + (slot / 2) * (CELL_HEIGHT + 14)
                photo(shot, RectF(x, top, x + CELL_WIDTH, top + PHOTO_HEIGHT), pixels)
            }
            close()
        }
    }

    private fun photo(shot: Shot, frame: RectF, pixels: Int) {
        canvas.drawRect(frame, Paint().apply { color = panel })
        if (shot.media.kind == "video") {
            text("Video Kaydı (MP4)", frame.left + 14, frame.centerY() - 8, 11f, true)
            text("Orijinal video dosyası bütünlük özetine dahildir.", frame.left + 14, frame.centerY() + 10, 8.5f, color = muted)
        } else {
            bitmap(shot, pixels)?.let { image ->
                val scale = min(frame.width() / image.width, frame.height() / image.height)
                val w = image.width * scale
                val h = image.height * scale
                val target = RectF(frame.centerX() - w / 2, frame.centerY() - h / 2, frame.centerX() + w / 2, frame.centerY() + h / 2)
                canvas.drawBitmap(image, null, target, Paint(Paint.FILTER_BITMAP_FLAG))
                image.recycle()
                circles(shot, target)
            }
        }
        text("${shot.room.name} · ${shot.step}", frame.left, frame.bottom + 13, 9.2f, true)
        text("${time(shot.media.capturedAtIsoUtc)} · #${shot.hash}", frame.left, frame.bottom + 25, 7.8f, color = muted)
        if (shot.damages.isNotEmpty()) {
            val notes = shot.damages.joinToString(" | ") { it.note + if (it.existedAtMoveIn) KNOWN else "" }
            layout("Hasar: $notes", CELL_WIDTH, 7.8f, true, pending, 3).drawAt(frame.left, frame.bottom + 29)
        }
    }

    private fun circles(shot: Shot, target: RectF) {
        canvas.save()
        canvas.clipRect(target)
        val fill = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = dot
            alpha = 51
        }
        val stroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = dot
            style = Paint.Style.STROKE
            strokeWidth = 2.2f
        }
        for (damage in shot.damages) {
            val (x, y, r) = damage.circle.project(target.width().toDouble(), target.height().toDouble())
            val cx = target.left + x.toFloat()
            val cy = target.top + y.toFloat()
            canvas.drawCircle(cx, cy, r.toFloat(), fill)
            canvas.drawCircle(cx, cy, r.toFloat(), stroke)
        }
        canvas.restore()
    }

    private fun bitmap(shot: Shot, pixels: Int): Bitmap? {
        val file = repository.mediaFileFor(shot.media)
        if (file != null) {
            val decoded = Photos.decode(file, pixels) ?: return null
            val scale = pixels.toFloat() / max(decoded.width, decoded.height)
            if (scale >= 1f) return decoded
            val small = Bitmap.createScaledBitmap(
                decoded, ceil(decoded.width * scale).toInt(), ceil(decoded.height * scale).toInt(), true
            )
            decoded.recycle()
            return small
        }
        // The sample report has no photo files, so the PDF shows its model rooms.
        if (!shot.media.id.startsWith("demo-")) return null
        val image = Bitmap.createBitmap(800, 600, Bitmap.Config.ARGB_8888)
        CanvasDrawScope().draw(Density(2f), LayoutDirection.Ltr, androidx.compose.ui.graphics.Canvas(Canvas(image)), Size(800f, 600f)) {
            drawSamplePhoto(shot.room, shot.media, KiraKanitLightColors)
        }
        return image
    }

    private fun appendix() {
        open()
        text("Parmak İzi Eki ve Onay Özeti", MARGIN, 54f, 16f, true)
        text("Manifest SHA-256: $manifest", MARGIN, 78f, 8.5f, true)
        var y = 88f
        // The latest decision of each person; the cover lists every record with its details.
        val summary = report.approvals.associate { it.partyName to decision(it.decision) }
            .map { (name, text) -> "$name: $text" }.joinToString(" · ")
            .ifEmpty { report.status.labelTr }
        y += layout("Onay Durumu: $summary", WIDTH - 2 * MARGIN, 10f, false, ink).drawAt(MARGIN, y) + 4
        clockNote()?.let { y += layout("Saat Farkı Notu: $it", WIDTH - 2 * MARGIN, 9f, true, pending).drawAt(MARGIN, y) + 4 }
        y += layout("Bağımsız doğrulama: $verifyUrl", WIDTH - 2 * MARGIN, 8.2f, false, ink).drawAt(MARGIN, y) + 14

        shots.forEachIndexed { index, shot ->
            // The signature block needs the end of the last page.
            if (y > HEIGHT - 54f || (index == shots.lastIndex && y > SIGNATURE_TOP - 6)) {
                close()
                open()
                y = 54f
            }
            text("%03d · %s / %s · %s · %s".format(index + 1, shot.room.name, shot.step, time(shot.media.capturedAtIsoUtc), shot.hash), MARGIN, y, 7.4f, color = muted)
            y += 11.5f
        }
        if (y > SIGNATURE_TOP) {
            close()
            open()
        }
        signatureBox()
        close()
    }

    private fun signatureBox() {
        box(SIGNATURE_TOP, HEIGHT - 44f)
        text("İsteğe Bağlı Islak İmza (HMK md. 205/1) ve Mevzuat Hatırlatması", 56f, HEIGHT - 136f, 9.5f, true)
        text("Fotoğraflar tarafların bilgisi dâhilinde çekilmiştir. Olağan yıpranma kiracıya yükletilemez (TBK md. 334);", 56f, HEIGHT - 120f, 8f, color = muted)
        text("tahliyede tespit edilen eksiklikler hemen yazılı bildirilmelidir (TBK md. 335; uyuşmazlıkta HMK md. 400).", 56f, HEIGHT - 108f, 8f, color = muted)
        text("Kiracı Ad Soyad / İmza: ________________________     Tarih: ___/___/20__", 56f, HEIGHT - 80f, 9f)
        text("Kiraya Veren / Yetkili Ad Soyad / İmza: ________________________", 56f, HEIGHT - 58f, 9f)
    }

    private fun clockNote(): String? {
        val drift = shots.mapNotNull { shot ->
            val server = shot.media.receivedAtServerIsoUtc ?: return@mapNotNull null
            runCatching {
                IntegrityEngine.evaluateClockDrift(Instant.parse(shot.media.capturedAtIsoUtc).epochSecond, Instant.parse(server).epochSecond)
            }.getOrNull()?.takeIf { it.warning }?.absDriftSeconds
        }.maxOrNull() ?: return null
        return "Uyarı: Bu kayıtta cihaz saati ile sunucu alış zamanı arasında ${max(1, drift / 60)} dakika fark tespit edilmiştir; sunucu alış zamanı esas alınır."
    }

    private fun qr(content: String): Bitmap? = runCatching {
        val hints = mapOf(EncodeHintType.ERROR_CORRECTION to ErrorCorrectionLevel.M, EncodeHintType.MARGIN to 1)
        val matrix = QRCodeWriter().encode(content, BarcodeFormat.QR_CODE, 320, 320, hints)
        Bitmap.createBitmap(matrix.width, matrix.height, Bitmap.Config.ARGB_8888).apply {
            for (x in 0 until width) for (y in 0 until height) setPixel(x, y, if (matrix[x, y]) Color.BLACK else Color.WHITE)
        }
    }.getOrNull()

    private companion object {
        const val WIDTH = 595
        const val HEIGHT = 842
        const val MARGIN = 44f
        const val CELL_WIDTH = 246f
        const val CELL_HEIGHT = 228f
        const val PHOTO_HEIGHT = 154f
        const val SIGNATURE_TOP = HEIGHT - 154f
        const val KNOWN = " (Girişte vardı)"
    }
}
