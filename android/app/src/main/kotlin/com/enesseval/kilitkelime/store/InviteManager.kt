package com.enesseval.kilitkelime.store

import com.enesseval.kilitkelime.core.model.HeardFrom
import android.annotation.SuppressLint
import android.content.Context
import android.util.Log
import com.enesseval.kilitkelime.BuildConfig
import android.provider.Settings
import com.enesseval.kilitkelime.KilitKelimeApp
import com.enesseval.kilitkelime.account.AccountManager
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.review.ClaimResult
import com.enesseval.kilitkelime.core.review.InviteStatus
import com.enesseval.kilitkelime.core.review.InviteRules
import com.enesseval.kilitkelime.core.review.Invites
import com.enesseval.kilitkelime.core.review.ShareTexts
import com.revenuecat.purchases.Purchases
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

/**
 * "Arkadaşını davet et" (docs/V1_4_3_PLAN.md §3): the rules are [Invites] in `:core`; here the device,
 * the `referral` function and RevenueCat. The server gives the Pro week, the app only reads it back.
 */
class InviteManager(private val app: KilitKelimeApp) {
    private val prefs = app.getSharedPreferences("kelime_invite", Context.MODE_PRIVATE)

    private val invites = Invites(
        object : Invites.Store {
            override fun get(key: String) = prefs.getString(key, null)
            override fun put(key: String, value: String?) = prefs.edit().putString(key, value).apply()
        },
        ::post,
        System::currentTimeMillis,
    )
    private val lock = Mutex()

    private val _status = MutableStateFlow(invites.status)
    val status: StateFlow<InviteStatus?> = _status.asStateFlow()

    /** Weeks not yet shown on Bugün. */
    private val _reward = MutableStateFlow(invites.newReward())
    val reward: StateFlow<Int?> = _reward.asStateFlow()

    init {
        ShareTexts.inviteCode = invites.code
    }

    val installedAt: Long get() = app.packageManager.getPackageInfo(app.packageName, 0).firstInstallTime

    fun canEnter(): Boolean = invites.canEnter(installedAt)

    private val userID: String? get() = if (Purchases.isConfigured) Purchases.sharedInstance.appUserID else null

    /** At launch, on resume and after signing in or out: the waiting referrer code, then the counts. */
    fun sync() {
        app.model.scope.launch {
            autoClaim()
            refresh()
        }
    }

    /** False when the server could not be reached. */
    suspend fun refresh(force: Boolean = false): Boolean = lock.withLock {
        val user = userID ?: return false
        val fresh = withContext(Dispatchers.IO) { invites.refresh(user, force) }
        publish()
        // A week earned while away: read the entitlement again.
        if (_reward.value != null) app.purchases.reloadEntitlement()
        fresh != null
    }

    suspend fun claim(input: String): ClaimResult = lock.withLock {
        val user = userID ?: return ClaimResult.ERROR
        val result = withContext(Dispatchers.IO) { invites.claim(input, user, device(), installedAt) }
        finish(result, auto = false)
        result
    }

    /** The install referrer's `utm_content`. */
    fun offerReferrer(code: String) {
        invites.offerReferrer(code)
        sync()
    }

    private suspend fun autoClaim() = lock.withLock {
        val user = userID ?: return
        val result = withContext(Dispatchers.IO) { invites.autoClaim(user, device(), installedAt) } ?: return
        if (BuildConfig.DEBUG) Log.i("InviteDebug", "autoClaim result=${result.raw}/${result.name} message=${result.message}")
        finish(result, auto = true)
    }

    private suspend fun finish(result: ClaimResult, auto: Boolean) {
        // An invite link brought them: "Nereden duydun?" is not asked (§5).
        if (auto && result.accepted && Analytics.heardFrom == null && app.model.onboardingDone.value != true) {
            Analytics.heardFrom = HeardFrom.INVITE.raw
            app.model.read { db -> HeardFrom.save(HeardFrom.INVITE, db) }
        }
        Analytics.signal(Analytics.Signal.INVITE_CLAIM, mapOf("result" to result.raw, "auto" to "$auto"))
        if (result.accepted) {
            val wasPro = app.model.isPro.value
            if (BuildConfig.DEBUG) Log.i("InviteDebug", "claim accepted (${result.name}), isPro before=$wasPro")
            app.purchases.reloadEntitlement()
            if (!wasPro) watchForPro()
        }
    }

    /** The week is granted on the server a little later: read the entitlement at 10 s, 60 s and 5 min. */
    private fun watchForPro() {
        app.model.scope.launch {
            var waited = 0L
            if (!app.model.isPro.value) {
                for (at in InviteRules.PRO_CHECKS_SECONDS) {
                    kotlinx.coroutines.delay((at - waited) * 1000)
                    waited = at
                    app.purchases.reloadEntitlement()
                    if (BuildConfig.DEBUG) Log.i("InviteDebug", "after ${at}s isPro=${app.model.isPro.value}")
                    if (app.model.isPro.value) break
                }
            }
            if (app.model.isPro.value) {
                withContext(Dispatchers.Main) {
                    android.widget.Toast.makeText(app, InviteRules.PRO_ARRIVED, android.widget.Toast.LENGTH_LONG).show()
                }
            }
        }
    }

    fun rewardSeen(count: Int) {
        invites.rewardSeen()
        _reward.value = null
        Analytics.signal(Analytics.Signal.INVITE_REWARD_SEEN, mapOf("count" to "$count"))
    }

    private fun publish() {
        ShareTexts.inviteCode = invites.code
        _status.value = invites.status
        _reward.value = invites.newReward()
    }

    /** The server keeps one claim per device; it only ever sees the hash. */
    @SuppressLint("HardwareIds")
    private fun device(): String {
        val id = Settings.Secure.getString(app.contentResolver, Settings.Secure.ANDROID_ID).orEmpty()
        return MessageDigest.getInstance("SHA-256").digest(id.toByteArray()).joinToString("") { "%02x".format(it) }
    }

    private fun post(body: String): String? = runCatching {
        val connection = URL("${AccountManager.URL}/functions/v1/referral").openConnection() as HttpURLConnection
        try {
            connection.requestMethod = "POST"
            connection.connectTimeout = 15_000
            connection.readTimeout = 20_000
            connection.doOutput = true
            connection.setRequestProperty("Content-Type", "application/json")
            connection.setRequestProperty("apikey", AccountManager.KEY)
            connection.setRequestProperty("Authorization", "Bearer ${AccountManager.KEY}")
            connection.outputStream.use { it.write(body.toByteArray()) }
            val reply = if (connection.responseCode != 200) null else connection.inputStream.use { it.readBytes().decodeToString() }
            if (BuildConfig.DEBUG) Log.i("InviteDebug", "server ${connection.responseCode}: ${reply?.take(200)}")
            reply
        } finally {
            connection.disconnect()
        }
    }.getOrNull()
}
