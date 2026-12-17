# Rig szkieletowy lisa (propozycja)

`lisek_rig.tscn` - scena Godot 4: Skeleton2D + 19 kosci Bone2D, sprite'y z `tekstury/`, animacje `idle` (autostart) i `walk`. Punkt (0,0) sceny jest pod stopami.
Ubranie: niebieska koszula, jeansy, bez krawata (przebarwienie oryginalu, bez nowych szwow i przetarc).

To rozszerzenie wobec standardu jednej klatki bazowej + ruchu proceduralnego (`scripts/lisek_visual.gd`). `lisek_baza.png` nie jest zmieniany.

Znane ograniczenia: drobne szczeliny w biodrach i barkach przy marszu, sztywne sprite'y (bez skinningu), punkty obrotu na oko, lekko rozmyte miejsce po wezle krawata przy kolnierzu.

## Odtwarzanie (python3, pillow, numpy, opencv)
- warstwy ubrania: `python3 assets/characters/lisek/sprites/layers/przebarw_ubranie.py assets/characters/lisek/sprites/layers jeans`
- scena w jeansach: `python3 assets/characters/lisek/animations/rig/generuj_scene.py assets/characters/lisek jeans` (wynik: `lisek_rig_jeans.tscn`, `tekstury_jeans/`)
- scena w oryginalnym stroju (zielona koszula, krawat): to samo bez ostatniego argumentu (nadpisze `lisek_rig.tscn` i `tekstury/`).
Podglad pozy: `_podglad_pozy.png`.
