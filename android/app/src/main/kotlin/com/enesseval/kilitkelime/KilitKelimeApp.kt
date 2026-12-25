package com.enesseval.kilitkelime

import android.app.Application
import com.enesseval.kilitkelime.account.AccountManager
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.data.AppModel
import com.enesseval.kilitkelime.lock.LockScreenUpdater
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.notifications.Channels
import com.enesseval.kilitkelime.notifications.Reminder
import com.enesseval.kilitkelime.store.PurchaseManager
import kotlinx.coroutines.launch

/**
 * Holds the app's few long-lived objects (a hand-written container instead of Hilt; see
 * docs/ANDROID_NOTES.md). Widgets, workers and receivers run in this process and use the same
 * database connection.
 */
class KilitKelimeApp : Application() {
    lateinit var model: AppModel
        private set
    lateinit var lockScreen: LockScreenUpdater
        private set
    lateinit var purchases: PurchaseManager
        private set
    lateinit var account: AccountManager
        private set
    lateinit var invites: com.enesseval.kilitkelime.store.InviteManager
        private set

    override fun onCreate() {
        super.onCreate()
        instance = this
        com.enesseval.kilitkelime.dev.DevTools.restore(this)
        model = AppModel(this)
        lockScreen = LockScreenUpdater(this, model)
        model.onDataChanged = { reason -> lockScreen.refresh(reason) }
        Channels.create(this)
        Analytics.start(this)
        com.enesseval.kilitkelime.analytics.CrashLog.install(this)
        com.enesseval.kilitkelime.analytics.CrashLog.sendPending(this)
        purchases = PurchaseManager(this, model)
        // Before any screen, receiver or worker can ask for a price (docs/SYNC.md, 1.4.4).
        purchases.configure()
        account = AccountManager(this, model, purchases)
        invites = com.enesseval.kilitkelime.store.InviteManager(this)
        com.enesseval.kilitkelime.store.InstallReferrer.sendOnce(this)
        model.scope.launch {
            model.open()
            model.refreshPro()
            com.enesseval.kilitkelime.lock.WidgetPresence.watch(this@KilitKelimeApp)
            lockScreen.refresh("launch")
            lockScreen.scheduleRotation()
            Reminder.schedule(this@KilitKelimeApp, model.read { db -> Settings.int(db, SettingKey.REMINDER_TIME) })
            purchases.start()
            invites.sync()
            account.start()
            com.enesseval.kilitkelime.notifications.CampaignNotifier.start(this@KilitKelimeApp)
            model.checkForContent()
            com.enesseval.kilitkelime.analytics.WidgetUsage.check(this@KilitKelimeApp)
        }
    }

    companion object {
        lateinit var instance: KilitKelimeApp
            private set
    }
}
