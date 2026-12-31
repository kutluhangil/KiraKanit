package dev.kutluhangil.kirakanit.data

import android.content.Context
import androidx.annotation.StringRes
import dev.kutluhangil.kirakanit.R

/** A sentence for the person, translated only when it is shown. */
data class UiText(@StringRes val id: Int, val args: List<Any> = emptyList()) {
    constructor(@StringRes id: Int, vararg args: Any) : this(id, args.toList())

    fun text(context: Context): String = context.getString(id, *args.map { if (it is UiText) it.text(context) else it }.toTypedArray())
}

/** An error whose reason the person can act on. */
open class UserFacingException(val reason: UiText) : Exception()

/** The other party approved content that has changed on this device since the link was sent. */
class OutdatedApprovalException : UserFacingException(UiText(R.string.share_status_outdated))
