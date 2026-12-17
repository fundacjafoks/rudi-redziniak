# Ilustracje Atlasu Wiedzy Rudiego

Atlas odczytuje obrazy wyłącznie z lokalnych plików **PNG**. Dzięki temu ilustracje działają offline. Pliki JPG/JPEG nie są używane.

## Standard grafik
- Format: PNG, najlepiej RGBA z przezroczystym tłem.
- Zalecany rozmiar: 512 × 512 px (minimum 256 × 256 px).
- Jeden obiekt lub gatunek na plik.
- Bez napisów, ramek, znaków wodnych i podpisów w samym obrazie.
- Spójny styl: przyjazna, czytelna ilustracja przyrodnicza pasująca do kreskówkowego świata gry.
- Obiekt wyśrodkowany, z bezpiecznym marginesem; nie ucinać uszu, ogonów, liści ani innych części.

## Dokładne nazwy plików

Nazwy odpowiadają identyfikatorom w `scripts/discovery_knowledge_catalog.gd`. Nie zmieniaj ich bez aktualizacji katalogu lub resolvera.

### Drzewa — `trees/`
`forest_tree.png`, `pine.png`, `oak.png`, `birch.png`, `beech.png`, `spruce.png`, `alder.png`

### Rośliny — `plants/`
`berries.png`, `herb.png`, `flower.png`

### Grzyby — `mushrooms/`
`mushroom.png`

### Ssaki — `mammals/`
`bobr.png`, `wydra.png`, `dzik.png`, `sarna.png`, `wilk.png`, `rys.png`, `niedzwiedz.png`, `zubr.png`, `los.png`, `lisek.png`, `borsuk.png`, `jez.png`, `wiewiorka.png`, `zajac.png`, `szop.png`, `chomik.png`, `kret.png`, `krolik.png`, `zyrafa.png`

### Ptaki — `birds/`
`sowa.png`

### Przedmioty i surowce — `items/`
`branch.png`, `loose_stone.png`, `rock_vein.png`

### Miejsca — `places/`
`building.png`

Łącznie: **35 ilustracji**.

## Jak dodać grafikę
1. Umieść PNG w odpowiednim katalogu z dokładną nazwą z listy.
2. Zatwierdź plik w repozytorium.
3. Godot 4.8 zaimportuje teksturę przy imporcie projektu.
4. `scripts/atlas_illustration_manager.gd` automatycznie odnajdzie obraz na podstawie identyfikatora hasła.
5. Ilustracja pojawi się jako miniatura na liście oraz większy obraz w szczegółach hasła.

Jeśli pliku jeszcze nie ma, Atlas pokaże pole zastępcze „Ilustracja zostanie dodana”. Brak ilustracji nie blokuje gry, odkrywania ani zapisu postępów.

Opcjonalne hasło może wskazać własną ścieżkę przez pole `illustration_path`, ale ścieżka musi prowadzić do PNG wewnątrz `res://assets/atlas/`.
