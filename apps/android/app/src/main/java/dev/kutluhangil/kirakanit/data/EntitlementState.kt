package dev.kutluhangil.kirakanit.data

object KiraKanitProducts {
    const val REPORT_PACK = "dev.kutluhangil.kirakanit.report_pack"
}

data class EntitlementState(val unlockedReportPack: Boolean = false) {
    fun canExportOrShare(isDemoReport: Boolean): Boolean = isDemoReport || unlockedReportPack

    /** Two rooms are free in every report. */
    fun isFreeRoomCaptureAllowed(currentCompletedRooms: Int): Boolean = unlockedReportPack || currentCompletedRooms < 2
}
