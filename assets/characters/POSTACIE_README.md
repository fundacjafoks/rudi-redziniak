# Postacie pociete na czesci (szkielet Godot 4)

21 postaci: bobr, borsuk, rys, szop, wydra, zajac, chomik, mysz, pig_cetkowany, pig_sweter, sarna, sowa, wilk, dzik, kret,
niedzwiedz, pig_kardigan, pig_ogrodniczki, wiewiorka, zyrafa, lisek.

Dla kazdej postaci:
- `<postac>/<postac>_baza.png`                      oryginal 1024x1024
- `<postac>/animations/rig/<postac>_rig.tscn`       Skeleton2D + Bone2D, animacje idle, walk, run, jump, land (punkt 0,0 pod stopami)
- `<postac>/animations/rig/tekstury/*.png`          czesci, `czesci.json` (pozycje), `kosci.json` (kosci)
- `<postac>/<postac>_player.tscn`                   CharacterBody2D + kolizja (prostokat dopasowany do wysokosci) + kamera

Wspolne:
- `assets/characters/player.gd`        sterowanie i przelaczanie animacji (idle/walk/run/jump/land)
- `assets/characters/input_setup.gd`   dodaje akcje move_left, move_right, jump, run (A/D, strzalki, spacja/W, Shift)
- `assets/ui/touch/`                   polprzezroczyste przyciski dotykowe (touch_controls.tscn), alfa 0.6, na telefonie pokazuja sie same
- `scenes/demo_postacie.tscn`          scena testowa: podloga + przycisk "nastepna postac" (uruchom F6)

Uzycie w grze: dodaj `<postac>_player.tscn` do sceny, a obok `assets/ui/touch/touch_controls.tscn`.
Test na PC: Project Settings > Input Devices > Pointing > Emulate Touch From Mouse.
Rozmiar: skala wezla Visual w `*_player.tscn` (domyslnie 0.25); kolizja: CollisionShape2D.

## Ograniczenia
- Ciete automatycznie po prostych liniach, bez dorysowywania: przy duzych wychyleniach widac ciete krawedzie.
- Uszy, oczy, usta nie sa osobnymi czesciami; ubranie jest zlane z cialem.
- Grafiki sa z przodu, wiec walk/run to "marsz z przodu", nie ruch z profilu.
- Animacja jump/land nie przesuwa postaci: wysokosc skoku daje fizyka w player.gd.
- Sceny i animacje nie byly uruchamiane w Godocie (sprawdzone tylko podgladem klatek).
