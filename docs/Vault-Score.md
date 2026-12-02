# Vault Wars: Ballada o Złotej Przełęczy

Autorska kompozycja i aranżacja w kameralnym, baśniowym klimacie. Flet i klarnet prowadzą melodię z wiolonczelą, a harfa akcentuje pojedyncze dźwięki. W walce dołącza róg i oszczędne uderzenia kotłów. Decydująca fala ma szybszy puls; zwycięstwo, porażka i remis mają oddzielne finały. Motyw, nuty, rytm i miks nie pochodzą z Heroes II ani z innej gry.

Utwory zaaranżowano na bazie **nagrań instrumentów**, ale nie jest to występ żywej orkiestry grającej tę partyturę. Próbki pochodzą z **Versilian Studios Chamber Orchestra 2 Community Edition**. Nagrania: Sam Gossner i Simon Dalzell; przygotowanie próbek: Elan Hickler/Soundemote, według informacji autorów. [Próbki i warunki użycia CC0](https://versilian-studios.com/vsco-community/), [licencja CC0-1.0](https://github.com/sgossner/VSCO-2-CE/blob/440300901dfe9275fd84e0b7763af1f8443ae62e/LICENSE), [dokładna wersja źródłowa i kredyty](https://github.com/sgossner/VSCO-2-CE/tree/440300901dfe9275fd84e0b7763af1f8443ae62e). Do gry trafia tylko sześć zmiksowanych plików Ogg Vorbis, bez oryginalnych WAV, samplera i zależności narzędziowych. Gra nie generuje muzyki w trakcie rozgrywki.

Pliki o niezmienionym kontrakcie: `menu.ogg`, `battle.ogg`, `finale.ogg` (pętle), `win.ogg`, `loss.ogg`, `draw.ogg` (krótkie zakończenia). Ustawienie Muzyka i ściszenie pod dialog pozostają w osobnym module gry.

## Ręczne odtworzenie w katalogu autora

Do pobrania 54 wybranych nagrań (ok. 113 MB) z przypiętego commitu i ich weryfikacji. Render wymaga NumPy, SciPy i FFmpeg z libvorbis; to nie są zależności gry ani APK.

```sh
python3 ci/fetch_vault_score_samples.py --out /tmp/vault-score-vsco
python3 ci/compose_vault_score.py --samples /tmp/vault-score-vsco
python3 ci/render_menu_music.py
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://ci/smoke_battle_score.gd
```
