# Campaign voices

The game bundles generated readings of the existing dwarven and goblin story
pages in Polish and English. A chapter opens its own small voice archive and
plays one page at a time. Page changes, skip and scene exit interrupt audio.
Opening the optional text reference also pauses the scene voice. The voice
toggle is shared with the saved Campaign voices setting.

Skip keeps the first mission briefing accessible, resumes an interrupted
battle, and goes to the reward summary or decision on a victory. Replays can
skip an introduction directly. Required choices and save retries still use
the existing game actions.

## Regenerating recordings

Install Piper 1.8.0 and FFmpeg locally. Download the three ONNX models and
their matching `.onnx.json` files from the revision in
`assets/audio/campaign/VOICE_CREDITS.txt` into a local models directory.
Use `pl_PL-darkman-medium`, `pl_PL-gosia-medium`, and `en_US-libritts-high`.
Run these from the project root after importing the project in Godot 4.2.2:

```sh
godot --headless --path . --script res://ci/collect_campaign_voices.gd -- /tmp/campaign-pages.json
python ci/render_campaign_voices.py /tmp/campaign-pages.json /path/to/models /tmp/vault-voice-cache assets/audio/campaign
```

The renderer uses the written speaker names to select consistent voices and
combines their speech into each visible page. Story pages are keyed by the
SHA-256 of the localized source text. Regenerate the corresponding audio
after changing dialogue so older recordings cannot play against new text.
Voice inference runs during asset authoring. Game builds and play require no
service, API key, model download or per-line synthesis.

## Spoken text and expression

The renderer keeps the original story page as the archive lookup key but strips
quotation marks and decorative symbols from the spoken text. It preserves
Polish accents and English contractions, normalizes ellipses and dashes into
pauses, and chooses restrained pitch, pace, level and pause variations by
sentence (grief, tension, urgency, question or neutral). Voices remain distinct
by character. This is lightweight prosody, not an emotion-conditioned model.

Run `python3 ci/render_campaign_voices.py --self-test` without model dependencies.
The Android build regenerates PL/EN archives when the source or renderer changes
and caches the generated packs. The APK contains the refreshed MP3 recordings;
no synthesis or network connection is required during gameplay.
