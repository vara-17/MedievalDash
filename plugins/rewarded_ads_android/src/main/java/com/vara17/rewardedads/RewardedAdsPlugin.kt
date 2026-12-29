package com.vara17.rewardedads

import android.app.Activity
import com.google.android.gms.ads.AdError
import com.google.android.gms.ads.AdRequest
import com.google.android.gms.ads.FullScreenContentCallback
import com.google.android.gms.ads.LoadAdError
import com.google.android.gms.ads.MobileAds
import com.google.android.gms.ads.rewarded.RewardedAd
import com.google.android.gms.ads.rewarded.RewardedAdLoadCallback
import com.google.android.ump.ConsentRequestParameters
import com.google.android.ump.UserMessagingPlatform
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.godot.plugin.UsedByGodot

// Carga y muestra anuncios con recompensa de AdMob. Antes del primero pide el
// consentimiento de privacidad (obligatorio en Europa) si hace falta.
class RewardedAdsPlugin(godot: Godot) : GodotPlugin(godot) {

    // Todo esto se usa solo desde el hilo principal de Android.
    private var ad: RewardedAd? = null
    private var ready = false

    override fun getPluginName() = "RewardedAds"

    override fun getPluginSignals(): Set<SignalInfo> = setOf(
        SignalInfo(LOADED),
        SignalInfo(FAILED, String::class.java),
        SignalInfo(REWARDED),
        SignalInfo(CLOSED),
    )

    // Pide un anuncio. Con "testing" (anuncios de prueba) no se pide consentimiento.
    @UsedByGodot
    fun loadAd(unitId: String, testing: Boolean) = onMain { act ->
        if (ready) {
            request(act, unitId)
        } else if (testing) {
            start(act, unitId)
        } else {
            askConsent(act, unitId)
        }
    }

    @UsedByGodot
    fun showAd() = onMain { act ->
        val current = ad
        if (current == null) {
            emit(FAILED, "No hay anuncio cargado")
            return@onMain
        }
        ad = null
        current.fullScreenContentCallback = object : FullScreenContentCallback() {
            override fun onAdDismissedFullScreenContent() = emit(CLOSED)
            override fun onAdFailedToShowFullScreenContent(error: AdError) = emit(FAILED, error.message)
        }
        current.show(act) { emit(REWARDED) }
    }

    private fun askConsent(act: Activity, unitId: String) {
        val info = UserMessagingPlatform.getConsentInformation(act)
        val finish = {
            if (info.canRequestAds()) start(act, unitId) else emit(FAILED, "Sin consentimiento para anuncios")
        }
        info.requestConsentInfoUpdate(
            act,
            ConsentRequestParameters.Builder().build(),
            { UserMessagingPlatform.loadAndShowConsentFormIfRequired(act) { finish() } },
            { finish() },
        )
    }

    private fun start(act: Activity, unitId: String) {
        // Google pide inicializar fuera del hilo principal.
        Thread {
            MobileAds.initialize(act) {
                act.runOnUiThread {
                    ready = true
                    request(act, unitId)
                }
            }
        }.start()
    }

    private fun request(act: Activity, unitId: String) {
        RewardedAd.load(act, unitId, AdRequest.Builder().build(), object : RewardedAdLoadCallback() {
            override fun onAdLoaded(loaded: RewardedAd) {
                ad = loaded
                emit(LOADED)
            }

            override fun onAdFailedToLoad(error: LoadAdError) {
                ad = null
                emit(FAILED, error.message)
            }
        })
    }

    private fun onMain(action: (Activity) -> Unit) {
        val act = activity
        if (act == null) {
            emit(FAILED, "Sin actividad de Android")
            return
        }
        act.runOnUiThread { action(act) }
    }

    private fun emit(signal: String, vararg values: Any) {
        runOnRenderThread { emitSignal(signal, *values) }
    }

    companion object {
        const val LOADED = "ad_loaded"
        const val FAILED = "ad_failed"
        const val REWARDED = "ad_rewarded"
        const val CLOSED = "ad_closed"
    }
}
