package dev.kutluhangil.kirakanit.core.integrity

object MeterOcrParser {
    private val readingRegex = Regex("\\d{3,8}([.,]\\d{1,3})?")

    fun extractReading(lines: List<String>): String? {
        val candidates = mutableListOf<String>()
        for (line in lines) {
            val compact = line.replace(" ", "")
            readingRegex.findAll(compact).forEach { match ->
                candidates.add(match.value)
            }
        }
        return candidates.maxByOrNull { it.length }
    }
}
