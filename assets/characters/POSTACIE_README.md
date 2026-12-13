# Postacie pociete na czesci (szkielet Godot 4)

Dla kazdej postaci: `<postac>/<postac>_baza.png` (oryginal, 1024x1024), `<postac>/animations/rig/<postac>_rig.tscn`
(Skeleton2D + Bone2D, animacje `idle` i `walk`, punkt (0,0) pod stopami), `tekstury/` (czesci PNG), `czesci.json` (pozycje) i `kosci.json`.

Czesci: head, neck, torso, left/right_upper_arm, forearm, hand, left/right_upper_leg, lower_leg, foot, tail (jesli jest).
`left_*` = lewa strona postaci. Czesci maja ukryte zakladki pod sasiadem (nie widac ich w pozie spoczynkowej).

Ograniczenia (cieto automatycznie po prostych liniach, bez dorysowywania): przy duzych wychyleniach moga byc widoczne
ciete krawedzie; uszy/oczy/usta nie sa osobnymi czesciami; ubranie jest zlane z cialem; ogon wiewiorki jest tylko czesciowo wydzielony.
Linie ciec sa w `tools/postacie/tnij_postac.py` (slownik `C`: neck, sh, el, wr, hand, hip, knee, ank, tl, tr, gap, tail).

Odtwarzanie: `python3 tools/postacie/tnij_postac.py assets/characters && python3 tools/postacie/buduj_rig.py assets/characters`
(wymaga pillow, numpy, opencv; w kazdym folderze postaci ma lezec `<postac>_baza.png`).
