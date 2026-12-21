package com.enesseval.kilitkelime.store

import com.enesseval.kilitkelime.KilitKelimeApp
import com.enesseval.kilitkelime.core.review.InviteRules
import android.content.Context
import com.android.installreferrer.api.InstallReferrerClient
import com.android.installreferrer.api.InstallReferrerStateListener
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.review.ShareTexts

/** `install.referrer` once, when the Play link carried a campaign (docs/V1_4_3_PLAN.md §2.7). */
object InstallReferrer {
    private const val PREFS = "kelime_referrer"
    private const val DONE = "done"

    fun sendOnce(context: Context) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (prefs.getBoolean(DONE, false)) return
        fun done() = prefs.edit().putBoolean(DONE, true).apply()
        runCatching {
            // Only a fresh install: an update's referrer is old news.
            val info = context.packageManager.getPackageInfo(context.packageName, 0)
            if (info.firstInstallTime != info.lastUpdateTime) {
                done()
                return
            }
            val client = InstallReferrerClient.newBuilder(context).build()
            client.startConnection(object : InstallReferrerStateListener {
                override fun onInstallReferrerSetupFinished(responseCode: Int) {
                    if (responseCode == InstallReferrerClient.InstallReferrerResponse.OK) {
                        runCatching {
                            val referrer = client.installReferrer.installReferrer
                            ShareTexts.referrer(referrer)?.let { Analytics.signal(Analytics.Signal.INSTALL_REFERRER, it) }
                            InviteRules.codeFromReferrer(referrer)?.let { (context.applicationContext as KilitKelimeApp).invites.offerReferrer(it) }
                            done()
                        }
                    }
                    runCatching { client.endConnection() }
                }

                // Tried again at the next launch.
                override fun onInstallReferrerServiceDisconnected() = Unit
            })
        }
    }
}
