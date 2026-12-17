# Lisek z Rędzin

Katalog głównej postaci gry „Rudi Rędziniak i Lisek z Rędzin”.

## Grafika bazowa

- `lisek_baza.png` – zaakceptowana, oryginalna grafika postaci.
- Pliku bazowego nie nadpisujemy podczas przygotowywania animacji.
- Wszystkie przyszłe klatki muszą zachować tę samą sylwetkę, proporcje i cechy rozpoznawcze postaci.

## Struktura

- `references/` – materiały referencyjne.
- `sprites/` – arkusze sprite'ów i dokumentacja ich układu.
- `animations/` – profile i docelowe animacje.
- `portraits/` – portrety, ikony dialogowe i ekspresje.

## Wygląd postaci

Lisek jest dwunożnym, antropomorficznym lisem. Zachowujemy brązowe futro, zielone oczy, kremowy pyszczek, czarny nos, ciemne końcówki uszu i puszysty ogon. Wygląd bazowy pozostaje spójny we wszystkich animacjach i kostiumach.

## Wykorzystanie w grze

Grafika `lisek_baza.png` jest wczytywana w demonstracyjnej scenie Godot 4 przez `scripts/main.gd`. Skrypt `scripts/lisek_visual.gd` dodaje delikatny ruch proceduralny podczas postoju i chodzenia.

Na obecnym etapie używamy jednej klatki bazowej. To wystarcza do testowania sterowania, skali postaci, kolizji i rozgrywki. Nie udajemy pełnej animacji klatkowej: naturalny ruch kończyn, ogona i widoki w różnych kierunkach zostaną dodane dopiero po przygotowaniu osobnych, zaakceptowanych rysunków.

Szczegóły standardu znajdują się w:
- `sprites/README.md`
- `animations/README.md`
