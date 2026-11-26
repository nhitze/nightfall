package app.nightfall

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.viewModels
import app.nightfall.domain.MixLibrary

class MainActivity : ComponentActivity() {
    private val viewModel: NightfallViewModel by viewModels()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            NightfallApp(viewModel)
        }
        handleQuickLaunch(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleQuickLaunch(intent)
    }

    private fun handleQuickLaunch(intent: Intent?) {
        val mixID = intent?.getStringExtra(MixLibrary.EXTRA_MIX_ID)
        if (!mixID.isNullOrBlank()) {
            viewModel.playMix(mixID)
        }
    }
}
