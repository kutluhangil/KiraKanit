package dev.kutluhangil.kirakanit.pdf

import android.graphics.Color
import android.graphics.Paint
import android.graphics.pdf.PdfDocument
import dev.kutluhangil.kirakanit.core.integrity.IntegrityEngine
import dev.kutluhangil.kirakanit.data.InspectionReport
import java.io.ByteArrayOutputStream

object AndroidPdfReportExporter {
    fun exportFilename(report: InspectionReport, dateIso: String): String =
        IntegrityEngine.buildPdfFilename(report.city, dateIso, report.kind, report.version)

    fun generatePdfBytes(report: InspectionReport): ByteArray {
        val doc = PdfDocument()
        val pageInfo = PdfDocument.PageInfo.Builder(595, 842, 1).create()
        val page = doc.startPage(pageInfo)
        val canvas = page.canvas

        val titlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.rgb(29, 59, 110)
            textSize = 24f
            isFakeBoldText = true
        }
        val bodyPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.rgb(15, 27, 45)
            textSize = 12f
        }
        val mutedPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.rgb(85, 98, 116)
            textSize = 10f
        }

        var y = 64f
        canvas.drawText("KiraKanıt · ${report.kind.labelTr} (v${report.version})", 44f, y, titlePaint)
        y += 28f
        canvas.drawText(report.propertyLabel, 44f, y, bodyPaint)
        y += 18f
        canvas.drawText("Adres: ${report.addressText}", 44f, y, mutedPaint)
        y += 24f

        report.rooms.forEach { room ->
            canvas.drawText(
                "${room.name}: ${room.photoCount} fotoğraf · ${room.noteCount} hasar notu",
                44f,
                y,
                bodyPaint
            )
            y += 16f
        }

        y += 16f
        canvas.drawText("Manifest SHA-256: ${report.manifestSha256}", 44f, y, mutedPaint)
        y += 16f
        canvas.drawText(
            "Bu kayıt bir hukuki görüş değildir; tarihli ve değiştirilemez durum kaydıdır.",
            44f,
            y,
            mutedPaint
        )

        doc.finishPage(page)
        val out = ByteArrayOutputStream()
        doc.writeTo(out)
        doc.close()
        return out.toByteArray()
    }
}
