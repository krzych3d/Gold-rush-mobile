# Vault Wars 0.8.2 (47) – prywatny pokój podczas przełączania aplikacji

Exact base: unsigned closed-alpha 0.8.1 code46, SHA256 8d10e81f0881b66a7409d61d477486750b6c54b1ebdefe6ce33f4ec116626c87.
The public main repository is an older project snapshot. This is a deliberately bounded release overlay, not a reconstruction of current full source from main. Do not rebuild main as the successor to 0.8.1.

Root cause: the existing deployed Cloudflare Durable Object immediately ended unpaired rooms on host disconnect; its resume branch required an already matched room; the Godot client erased its invitation and private ticket before first pairing. Android switching out to Messenger therefore lost the code.

Changes:
- The Worker retains the pre-match room for two minutes after transport loss, bounded by the original ten-minute invitation expiry. Explicit leave is immediate. The timer never extends on repeated retries or guest arrival.
- A new guest can reserve an available seat with the existing invite while the host is away, but no match packets or game board start before the host returns. A valid private ticket is required to resume the same seat. Stale pre-match socket replacement is authenticated, rotated tokens and duplicate guest protections remain. Older v2 clients can still join normally with an online host.
- The Godot host copies the same invite, handles Android application pause/resume, preserves its private ticket and code, disables creation/join while reconnecting and displays Polish/English status. Both Classic and Last Coin remain supported. Existing post-match 60+60 second recovery and authoritative sync are unchanged.
- Process termination/relaunch is not a supported persisted recovery path; user should return to the still-running app within two minutes.

Deployment order: test Worker -> deploy existing Cloudflare Worker vault-wars-duel-test with the same Durable Object binding, migration/tag and URL (no new service) -> validate with ephemeral room -> sign the exact code47 AAB with existing upload key -> closed Alpha only. **Do not install code47 on the unpatched Worker.** No production release. The wrapper/QA scripts are not part of the application bundle.

Tests:
- Real local Cloudflare workerd, existing v2 regression: invite, binary relay, both seats, 60+60, sync, no duplicate extension, explicit close.
- Real local Cloudflare workerd: host background + queued guest, same code, private ticket auth, early binary blocked; stale socket takeover, token rotation/replay protection and old guest compatibility; two peers disconnect before first pairing and recover; explicit leave; real 120-second expiry, stale code rejected.
- Exact candidate assets through actual Godot invite entry: Classic/VW2 and Last Coin/VWC1, portrait 360×640 and landscape 844×390. Real Godot lifecycle notifications (not physical Android), code copy action, actual paste handler, waiting guest, same-code resume, real game boards PREP/ATTACK, explicit leave.
- ZIP invariants: four changed existing entries, two removed old transport GDC/remap entries, one added transport source; untouched dialogue archive bytes and all other entries byte-identical.
- The live WSS handshake from this cloud's network timed out before creating a room; live deployment and physical two-device Android Messenger validation remain pending.

Unsigned output SHA256 6e671d46183653a55bf7cc33a241ed1859728a9fa2d9c8fda4471bf40c1cd972.
Rebuild: python3 package-0.8.2.py <exact code46 unsigned AAB> <new .aab>.
