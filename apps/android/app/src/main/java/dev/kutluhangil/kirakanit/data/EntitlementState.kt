package dev.kutluhangil.kirakanit.data

object KiraKanitProducts {
    const val REPORT_PACK = "dev.kutluhangil.kirakanit.report_pack"
    const val AGENT_MONTHLY = "dev.kutluhangil.kirakanit.agent_monthly"
}

data class EntitlementState(
    val unlockedReportPack: Boolean = false,
    val activeAgentSubscription: Boolean = false
) {
    fun canExportOrShare(isDemoReport: Boolean): Boolean =
        isDemoReport || unlockedReportPack || activeAgentSubscription

    fun isFreeRoomCaptureAllowed(currentCompletedRooms: Int): Boolean =
        unlockedReportPack || activeAgentSubscription || currentCompletedRooms < 2
}
