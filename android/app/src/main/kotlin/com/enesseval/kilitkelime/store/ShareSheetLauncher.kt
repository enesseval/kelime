package com.enesseval.kilitkelime.store

import android.app.PendingIntent
import android.content.ClipData
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.content.FileProvider
import com.enesseval.kilitkelime.KilitKelimeApp
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.review.ShareMomentPolicy
import com.enesseval.kilitkelime.core.review.ShareProgress
import com.enesseval.kilitkelime.core.review.ShareTexts
import java.io.File
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/**
 * The system share sheet for card images. The chosen app comes back through an `IntentSender`
 * ([ShareChosenReceiver]) and becomes `share.completed`'s `target` (docs/V1_4_3_PLAN.md §2.7).
 */
object ShareSheetLauncher {
    const val MANUAL = "manual"
    private const val KIND = "kind"
    private const val MOMENT = "moment"
    private const val INVITE = "invite"

    /** A suggested share is in the sheet and no app has been chosen yet. */
    @Volatile private var waiting = false

    fun image(context: Context, file: File, text: String, kind: String, moment: String, fromPrompt: Boolean = false) {
        val uri = FileProvider.getUriForFile(context, "${context.packageName}.files", file)
        val send = Intent(Intent.ACTION_SEND).setType("image/png")
            .putExtra(Intent.EXTRA_STREAM, uri).putExtra(Intent.EXTRA_TEXT, text).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        // The sheet itself reads the picture for its preview; the grant reaches it through the clip data.
        send.clipData = ClipData.newRawUri(null, uri)
        waiting = fromPrompt
        context.startActivity(Intent.createChooser(send, "Paylaş", callback(context, kind, moment).intentSender).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }

    /** The invite link as text; the chosen app becomes `invite.shared`'s `target`. */
    fun invite(context: Context, text: String) {
        val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text)
        waiting = false
        context.startActivity(Intent.createChooser(send, "Paylaş", callback(context, INVITE, MANUAL).intentSender).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }

    private fun callback(context: Context, kind: String, moment: String): PendingIntent {
        val chosen = Intent(context, ShareChosenReceiver::class.java).putExtra(KIND, kind).putExtra(MOMENT, moment)
        // Mutable: the system adds the chosen component to the (explicit) intent.
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0
        return PendingIntent.getBroadcast(context, 0, chosen, flags)
    }

    /** Called on resume: the sheet was closed without choosing an app (the callback gets a moment to arrive). */
    fun checkCancelled(app: KilitKelimeApp) {
        if (!waiting) return
        app.model.scope.launch {
            delay(1500)
            if (!waiting) return@launch
            waiting = false
            app.model.read { db -> ShareProgress.save(ShareMomentPolicy.declined(ShareProgress.load(db), app.model.clock.today), db) }
        }
    }

    internal fun chosen(app: KilitKelimeApp, intent: Intent) {
        waiting = false
        val component: ComponentName? = if (Build.VERSION.SDK_INT >= 33) {
            intent.getParcelableExtra(Intent.EXTRA_CHOSEN_COMPONENT, ComponentName::class.java)
        } else {
            @Suppress("DEPRECATION") intent.getParcelableExtra(Intent.EXTRA_CHOSEN_COMPONENT)
        }
        val target = ShareTexts.target(component?.packageName ?: "", component?.className ?: "")
        if (intent.getStringExtra(KIND) == INVITE) {
            Analytics.signal(Analytics.Signal.INVITE_SHARED, mapOf("target" to target))
            return
        }
        Analytics.signal(
            Analytics.Signal.SHARE_COMPLETED,
            mapOf(
                "kind" to (intent.getStringExtra(KIND) ?: ""),
                "moment" to (intent.getStringExtra(MOMENT) ?: MANUAL),
                "target" to target,
            ),
        )
        app.model.scope.launch {
            app.model.read { db -> ShareProgress.save(ShareMomentPolicy.completed(ShareProgress.load(db)), db) }
        }
    }
}

class ShareChosenReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        ShareSheetLauncher.chosen(context.applicationContext as KilitKelimeApp, intent)
    }
}
