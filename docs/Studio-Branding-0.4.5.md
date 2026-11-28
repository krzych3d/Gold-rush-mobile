# Dragonforge Studio — Vault Wars 0.4.5

The application opens with a crimson/obsidian dragon and forge emblem, a warm
fiery sheen, **Dragonforge Studio** and the creator credit **krzych3d**. The studio
name is a working creative choice; this change does not establish trademark or
company registration. Brand strings live in `scripts/studio_branding.gd`.

The separate `startup.tscn` cold-launch scene shows the identity for 2.8 seconds
while requesting the existing game scene through Godot's threaded resource
loader. The player can skip with a tap, Enter, Space, Escape or Android Back. If
resources are still loading, skipping waits for the actual load to finish; it
does not invent progress. Failure presents a retry action. Early exit waits for
an outstanding resource request before resource-loader shutdown.

The emblem fades in/out unless the player's saved reduced-motion option is on.
There are no video files, shaders, particle loops or new background audio. The
intro respects the saved language and both orientations. The native Godot boot
image also uses the red dragon. Main-menu music begins with the game scene.
Replay/menu scene reloads continue to use `main.tscn` directly, so they do not
repeat the studio screen. Permanent PL/EN creator credits are in settings.

The launcher icon depicts a cursed golden vault, crossed blades and violet soul
light. The Android export explicitly provides a classic icon and both adaptive
layers, including dark background and safety padding. Godot's project icon is
also replaced. Export version is 0.4.5, code 11.

The five new shipping PNGs total about 1 MiB. Original art was generated with the
built-in image generator; the studio emblem was edited to the user's requested
red/black palette. `ci/pack_branding.gd` only resizes and pads these originals for
the required platform sizes. Generation prompts, source hashes and output hashes
are recorded in `art_sources/studio-branding-2026-11-28.json`.

`ci/smoke_studio_intro.gd` checks real automatic/skipped scene transitions, PL/EN,
reduced motion, five portrait/landscape layouts, permanent credits and the direct
gameplay reload path. `ci/verify_android_apk.py` also checks packaged startup and
launcher assets. Rendering and native Android packaging are distinct checks;
physical-device startup timing and launcher display still require device QA.

Public APK publication remains subject to the existing compatible-signing-key
guard. A local QA-signed export must not be installed as a replacement for a
player's existing APK. No account save schema or battle rules change here.
