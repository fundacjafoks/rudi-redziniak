# Rig szkieletowy lisa (propozycja)

`lisek_rig.tscn` - scena Godot 4: Skeleton2D + 19 kosci Bone2D, sprite'y z `sprites/layers/_rozdzielone`, animacje `idle` i `walk` (autostart `idle`). Punkt (0,0) sceny jest pod stopami.

To rozszerzenie wobec obecnego standardu (jedna klatka bazowa + ruch proceduralny w `scripts/lisek_visual.gd`): rig wymaga zaakceptowania rozbicia na czesci. `lisek_baza.png` nie jest zmieniany.

Znane ograniczenia: drobne szczeliny w biodrach i barkach przy marszu (ubranie wtopione w cialo), sztywne sprite'y (bez skinningu), punkty obrotu ustawione na oko.

Odtworzenie sceny: `python3 assets/characters/lisek/animations/rig/generuj_scene.py assets/characters/lisek`
Podglad pozy: `_podglad_pozy.png`.
