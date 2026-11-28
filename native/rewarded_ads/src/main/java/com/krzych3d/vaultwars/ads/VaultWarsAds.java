package com.krzych3d.vaultwars.ads;

import android.app.Activity;
import com.google.android.gms.ads.AdError;
import com.google.android.gms.ads.AdRequest;
import com.google.android.gms.ads.FullScreenContentCallback;
import com.google.android.gms.ads.LoadAdError;
import com.google.android.gms.ads.MobileAds;
import com.google.android.gms.ads.RequestConfiguration;
import com.google.android.gms.ads.rewarded.RewardedAd;
import com.google.android.gms.ads.rewarded.RewardedAdLoadCallback;
import com.google.android.ump.ConsentInformation;
import com.google.android.ump.ConsentRequestParameters;
import com.google.android.ump.UserMessagingPlatform;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;
import java.util.HashSet;
import java.util.Set;

/** Opt-in rewarded ads only. SDK work and consent UI run on the activity thread. */
public final class VaultWarsAds extends GodotPlugin {
    private String active = "";
    private RewardedAd loaded;
    private boolean initialized;
    private boolean showing;

    public VaultWarsAds(Godot godot) { super(godot); }
    @Override public String getPluginName() { return "VaultWarsAds"; }
    @Override public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> signals = new HashSet<>();
        signals.add(new SignalInfo("ad_loaded", String.class));
        signals.add(new SignalInfo("ad_shown", String.class));
        signals.add(new SignalInfo("reward_earned", String.class));
        signals.add(new SignalInfo("ad_closed", String.class));
        signals.add(new SignalInfo("ad_failed", String.class, String.class));
        signals.add(new SignalInfo("privacy_closed", Boolean.class));
        return signals;
    }
    private void onUi(Runnable task) {
        Activity activity = getActivity();
        if (activity != null && !activity.isFinishing()) activity.runOnUiThread(task);
    }
    private boolean owns(String token) { return !token.isEmpty() && active.equals(token); }
    private void fail(String token, String stage) {
        if (!owns(token)) return;
        active = "";
        loaded = null;
        showing = false;
        emitSignal("ad_failed", token, stage);
    }

    @UsedByGodot public void load_rewarded(String token, String unitId) {
        onUi(() -> {
            if (!active.isEmpty()) {
                emitSignal("ad_failed", token, "busy");
                return;
            }
            active = token;
            ConsentInformation consent = UserMessagingPlatform.getConsentInformation(getActivity());
            consent.requestConsentInfoUpdate(getActivity(), new ConsentRequestParameters.Builder().build(),
                () -> {
                    if (!owns(token)) return;
                    UserMessagingPlatform.loadAndShowConsentFormIfRequired(getActivity(), formError -> {
                        if (!owns(token)) return;
                        if (formError != null || !consent.canRequestAds()) {
                            fail(token, "consent");
                            return;
                        }
                        initializeAndLoad(token, unitId);
                    });
                }, error -> fail(token, "consent"));
        });
    }
    private void initializeAndLoad(String token, String unitId) {
        if (!owns(token)) return;
        if (initialized) { load(token, unitId); return; }
        MobileAds.setRequestConfiguration(new RequestConfiguration.Builder()
            .setMaxAdContentRating(RequestConfiguration.MAX_AD_CONTENT_RATING_T).build());
        new Thread(() -> MobileAds.initialize(getActivity(), status -> onUi(() -> {
            initialized = true;
            if (owns(token)) load(token, unitId);
        })), "VaultWarsAdInit").start();
    }
    private void load(String token, String unitId) {
        RewardedAd.load(getActivity(), unitId, new AdRequest.Builder().build(), new RewardedAdLoadCallback() {
            @Override public void onAdFailedToLoad(LoadAdError error) { fail(token, "load"); }
            @Override public void onAdLoaded(RewardedAd ad) {
                if (!owns(token)) return;
                loaded = ad;
                emitSignal("ad_loaded", token);
            }
        });
    }
    @UsedByGodot public void show_rewarded(String token) {
        onUi(() -> {
            if (!owns(token) || loaded == null || showing) { fail(token, "show"); return; }
            RewardedAd ad = loaded;
            loaded = null;
            showing = true;
            final boolean[] rewarded = {false};
            ad.setFullScreenContentCallback(new FullScreenContentCallback() {
                @Override public void onAdShowedFullScreenContent() { emitSignal("ad_shown", token); }
                @Override public void onAdFailedToShowFullScreenContent(AdError error) { fail(token, "show"); }
                @Override public void onAdDismissedFullScreenContent() {
                    if (owns(token)) { active = ""; showing = false; }
                    emitSignal("ad_closed", token);
                }
            });
            // Grant only from Google's earned-reward callback, never dismissal.
            ad.show(getActivity(), reward -> {
                if (!rewarded[0]) {
                    rewarded[0] = true;
                    emitSignal("reward_earned", token);
                }
            });
        });
    }
    @UsedByGodot public void cancel_loading(String token) {
        onUi(() -> {
            if (owns(token) && !showing) { active = ""; loaded = null; }
        });
    }
    @UsedByGodot public void show_privacy_options() {
        onUi(() -> {
            if (!active.isEmpty()) { emitSignal("privacy_closed", false); return; }
            ConsentInformation consent = UserMessagingPlatform.getConsentInformation(getActivity());
            consent.requestConsentInfoUpdate(getActivity(), new ConsentRequestParameters.Builder().build(), () -> {
                if (consent.getPrivacyOptionsRequirementStatus() == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED) {
                    UserMessagingPlatform.showPrivacyOptionsForm(getActivity(), error -> emitSignal("privacy_closed", error == null));
                } else {
                    emitSignal("privacy_closed", true);
                }
            }, error -> emitSignal("privacy_closed", false));
        });
    }
}
