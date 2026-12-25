package com.enesseval.kilitkelime

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import com.enesseval.kilitkelime.core.model.WinterTheme
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import com.enesseval.kilitkelime.ui.Root
import com.enesseval.kilitkelime.ui.theme.KelimeTheme
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.launch

class MainActivity : ComponentActivity() {
    /** The last deep link (widget, notification, tile, shared list), consumed by the router. */
    val links = MutableStateFlow<Intent?>(null)

    override fun onCreate(savedInstanceState: Bundle?) {
        val app = application as KilitKelimeApp
        installSplashScreen().setKeepOnScreenCondition { !app.model.isOpen && app.model.startup.value.second == 0.0 }
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
        links.value = intent
        debugInviteClaim(intent)
        setContent {
            // Read once before the first frame, so a winter screen does not open light and then darken.
            val stored = remember { runBlocking { app.model.prefs.flow.first() } }
            val settings by app.model.prefs.flow.collectAsState(initial = stored)
            resumes.intValue // The date may have moved on while away (1 March ends the dark).
            val winter = !(BuildConfig.DEBUG && app.model.devShot) &&
                WinterTheme.active(app.model.clock.today, settings.winterTheme, isSystemInDarkTheme())
            KelimeTheme(forceDark = winter) { Root(this, app) }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        links.value = intent
        debugInviteClaim(intent)
    }

    override fun onStart() {
        super.onStart()
        (application as KilitKelimeApp).model.appStarted()
    }

    override fun onStop() {
        super.onStop()
        if (!isChangingConfigurations) (application as KilitKelimeApp).model.appStopped()
    }

    private val resumes = mutableIntStateOf(0)

    override fun onResume() {
        super.onResume()
        resumes.intValue++
        val app = application as KilitKelimeApp
        com.enesseval.kilitkelime.lock.WidgetPresence.refresh(app)
        // Back from the share sheet without a chosen app: counts like "Şimdi değil".
        com.enesseval.kilitkelime.store.ShareSheetLauncher.checkCancelled(app)
        // The slot may have changed while the app was away; also pick up a new day.
        app.model.scope.launch {
            com.enesseval.kilitkelime.analytics.PermissionSignal.daily(app, app.model.prefs.current().notificationsRequested)
            if (app.model.isOpen) {
                app.model.refreshPro()
                app.model.changed("resume")
            }
            com.enesseval.kilitkelime.lock.LockSignals.daily(app)
            app.account.sync()
            app.invites.sync()
        }
    }

    /** Debug builds only: `adb shell am start -n <pkg>/com.enesseval.kilitkelime.MainActivity --es inviteclaim CODE` takes the install-referrer path. */
    private fun debugInviteClaim(intent: Intent?) {
        if (!com.enesseval.kilitkelime.BuildConfig.DEBUG) return
        if (intent?.hasExtra("shotmode") == true) (application as com.enesseval.kilitkelime.KilitKelimeApp).model.devShot = intent.getBooleanExtra("shotmode", false)
        val code = intent?.getStringExtra("inviteclaim") ?: return
        android.util.Log.i("InviteDebug", "hook: offering $code as the referrer code")
        (application as com.enesseval.kilitkelime.KilitKelimeApp).invites.offerReferrer(code)
    }
}
