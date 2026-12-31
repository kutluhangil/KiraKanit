package dev.kutluhangil.kirakanit

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitTheme
import dev.kutluhangil.kirakanit.data.KiraKanitApp
import dev.kutluhangil.kirakanit.ui.RootScreen

private val RedHatDisplay = FontFamily(
    Font(R.font.red_hat_display_500, FontWeight.Medium),
    Font(R.font.red_hat_display_600, FontWeight.SemiBold),
    Font(R.font.red_hat_display_700, FontWeight.Bold),
    Font(R.font.red_hat_display_800, FontWeight.ExtraBold)
)

class MainActivity : ComponentActivity() {
    private val container by lazy { (application as KiraKanitApp).container }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            KiraKanitTheme(RedHatDisplay) { RootScreen(container) }
        }
    }

    override fun onStart() {
        super.onStart()
        // Uploads may have finished and purchases may have changed while the app was away.
        container.syncFinishedUploads()
        container.scheduleUploads()
        container.billing.refresh()
    }
}
