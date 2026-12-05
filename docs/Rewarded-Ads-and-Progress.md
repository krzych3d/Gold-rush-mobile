# Optional duel rewards and automatic progress storage

Version 0.4.4 adds an opt-in reward offer to a completed ordinary duel. Campaign
and tutorial results do not offer or load advertisements. A duel must finish at
least one wave, run at least 15 seconds and save its account reward successfully.
There is one reward of **50 memory shards** per match, credited only from the
native SDK earned-reward callback. Closing, skipping, timing out or failing to
load an advertisement grants nothing. Replay and menu actions remain visible.

Ordinary duels also award **10 shards for a win** and **5 for a loss**, without
watching an ad; the optional reward remains 50. Each faction offers the same
four paid costume tiers: **100 / 120 / 140 / 160 shards**. The first is ten wins
or twenty losses; the festival look is 160 and remains optional. The base outfit
is free and the campaign outfit still unlocks only by completing the faction
campaign. Ownership and the debit share an atomic wallet write. Price changes
do not modify past purchases or combat statistics.
Confirmed rewards whose write fails can be saved again without watching a new
ad. This pending retry survives scene changes, but cannot survive process death
if the device refuses every write.

## Android integration and activation

The Java bridges compile against Godot **4.2.2**, JDK 17, compile SDK 35, Google
Mobile Ads **24.9.0** and UMP **4.0.0**. Ads require Android 7/API 24 or later.
`ci/prepare_android_ads.py` prepares the official Godot Gradle template and builds
the AARs; generated dependencies and AARs are not committed. Native libraries
stay compressed to limit APK size. Battle processing does not poll ads.

An ad-enabled preview must use Gradle and the native plugin. The previous
non-Gradle Android previews excluded the bridge and did not declare Internet,
so they could not load even a demo ad.

For a **test-only** preview, use the separate preview package and its existing
preview certificate, keep `INTERNET` enabled, and stage a config containing only
`[admob] enable_live_ads=false` and `[runtime] preview_test_ads=true` (one key per
line under its INI section). Use the Android debug export and
`ci/prepare_android_ads.py --preview-no-backup` in a disposable export stage.
The local Gradle archive can be given via `--gradle-distribution`; it is checked
against the pinned SHA-256. Run `ci/verify_preview_test_ads.py NEW.apk PREVIOUS.apk
--tools PATH_TO_ANDROID_BUILD_TOOLS` before distribution. It checks the preview
package/certificate, installed SDK/bridge markers, and rejects publisher IDs.

The preview uses only [Google's demo units](https://developers.google.com/admob/android/test-ads)
and does **not** earn revenue. Keep release ads disabled unless
`enable_live_ads` is set explicitly and both IDs belong to the same publisher.
The Android progress bridge stays included when advertisements are disabled.

After an explicit reward tap, UMP updates consent information and presents any
required consent form before SDK initialization or an ad request. Privacy choices
are available in settings. No publisher account, consent-message configuration or
production advertising traffic has been verified by these source changes.

## Saves without transferable codes

The former `VW1` XP recovery code and import/export UI have been removed. Existing
local save data is preserved. Account XP, campaign completion, stars and choices,
wallet ownership/balance, equipped costumes and presentation settings remain
automatically saved in the application's private files directory.

Android Auto Backup is enabled, with explicit pre-Android-12 and Android-12+
whitelists. Only `account_progress.cfg`, `account_wallet.cfg`, `wardrobe.cfg`, their
`.bak` files and `presentation.cfg` can enter backup or device transfer. Temporary
writes, SDK preferences, ad consent, signing files and diagnostics are excluded.
The settings screen links to Android's backup settings.

Backup requires an available Android backup service, an enabled device backup
and the player's account. Android decides when it runs and restores eligible app
data during device setup or installation. This is **not** Google Play Games login,
immediate multi-device synchronization or server-side anti-cheat. Local modified
save files are not a trusted server currency ledger. There is no shareable game
code that grants another player the same progress. A real account-backed cloud
restore still needs to be checked on a device; desktop save reload tests are not
proof that a Google backup has run.

## Preserve the publisher signing identity before publishing

The old debug workflow generated a new random signing key on every build. Such
builds cannot update one another in place. Do not uninstall the player's current
app or clear its data as a workaround: that can remove the only local save.

The workflow now skips APK publication unless these GitHub Actions repository
secrets are configured:

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Base64 of the keystore that signed the existing APK |
| `ANDROID_KEYSTORE_PASSWORD` | Its store password |
| `ANDROID_KEY_ALIAS` | The signing key alias |
| `ANDROID_KEY_PASSWORD` | The key password |

Enter these in **Settings → Secrets and variables → Actions**, never in source,
issue comments or chat. Keep an independent private backup of the keystore.
`ci/configure_signing.py` validates the certificate against
`config/android_signing_certificate.sha256` (the published 0.4.3 certificate), then
rewraps the same key into a private temporary PKCS12 file for Godot's single
password export interface. It never creates a replacement signing identity. The
export preset containing credentials is excluded from the APK; no keystore is
uploaded as an artifact. `ci/verify_android_apk.py` checks the exported certificate
again before publishing.

The prior runner's private key was not retained by that workflow. The owner may
have an independent copy; it cannot be extracted from the distributed APK. If
there is no copy, plan a save migration before choosing a new stable identity.
Changing the certificate pin alone does not migrate existing app data. Local QA
builds use a separate test signer and must not be presented as safe updates.

## Validation

`ci/smoke_rewarded_ads.gd` exercises real game screens with an injected CI-only
provider: offer eligibility, callback ordering, duplicate/late callbacks,
cancel/skip/offline/timeout, write retry, atomic purchases, PL/EN and phone
orientations. It does not watch a real Google advertisement. The fake provider is
excluded from Android exports. `ci/smoke_progress_storage.gd` reloads the actual
save formats and checks removal of code import. `ci/smoke_android_configuration.py`
checks backup whitelists and signing success/failure paths with a temporary key.
`ci/verify_android_apk.py` inspects packaged manifest, backup rules, SDK/classes,
shipping scripts and signing identity. Full physical-device ad/consent, rotation,
cloud restore and performance checks remain release acceptance tasks.

Primary references: [Android Auto Backup](https://developer.android.com/identity/data/autobackup),
[application signing](https://developer.android.com/studio/publish/app-signing),
[rewarded ads](https://developers.google.com/admob/android/rewarded),
[UMP consent](https://developers.google.com/admob/android/privacy).
