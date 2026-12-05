# Szybka gra: poziom SI

Na ekranie wyboru rasy, obok planszy, wybierz **Trening**, **Standard**,
**Weteran** lub **Adaptacyjny**. Standard zachowuje dotychczasowe zachowanie
bota i jest domyślny. Trening ma czytelniejszą rotację najazdów i mniej
zakupów. Weteran zabezpiecza skarbiec i reaguje na skład poprzednich fal.

Adaptacyjny zaczyna od Standardu. Dwa wyraźne wyniki w tę samą stronę
podnoszą lub obniżają poziom o jeden przed następnym meczem. Liczymy
rozegrane pojedynki z co najmniej dwiema falami. Wygrana ze skarbcem
poniżej 300 złota jest bliska i przerywa serię, zaś remis i krótki mecz
nie zmieniają profilu. Wynik pokazuje poziom następnego bota, gdy się
zmieni. Ręczne tryby nie aktualizują profilu adaptacyjnego.

Poziom jest ustalany przed pojedynkiem i obowiązuje do końca.
Bot nadal płaci te same ceny, a jednostki, nagrody i skarbce działają
na tych samych zasadach. Brak bonusów przy przegrywaniu i wglądu w
kolejkę ruchów gracza. Kampania i samouczek zachowują swoje reguły.
Wybór oraz mały profil wyników zostają na urządzeniu; gra niczego
nie wysyła do modelu ani na serwer.

## Weryfikacja

Godot 4.2.2 z katalogu projektu:

```sh
godot --headless --path . --script res://ci/smoke_quick_difficulty.gd
godot --headless --path . --script res://ci/measure_quick_difficulty.gd
```

Pierwszy test sprawdza zapisy, zmianę poziomu dopiero po meczu i ekran
wyboru w trzech rozmiarach. Drugi rozgrywa po 48 pojedynków na poziom
z tym samym ziarnem losowym i weryfikuje rosnącą trudność w symulacji
(dodaj `-- --full` na trzy ziarna). Wyniki botów nie dowodzą, że podobnie
odczują to gracze. W próbie z ludźmi warto pytać, czy poziom był uczciwy,
gdzie nastąpił pierwszy trudny moment i czy wynik miał zrozumiałą przyczynę.
