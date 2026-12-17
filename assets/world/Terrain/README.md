# Terrain — tekstury terenu

Wszystkie tekstury w tym folderze są używane przez renderer świata gry Rudi Rędziniak.

## Wymagania
- Wyłącznie PNG (nie JPG, JPEG ani SVG).
- Preferowany rozmiar źródłowy: 1024 × 1024 px.
- Widok z góry (top-down), ręcznie malowany styl cartoon/storybook.
- Tekstury podłoża powinny być bezszwowe (seamless/tileable), aby można je było powtarzać bez widocznych łączeń.
- Pełne podłoża: RGB lub RGBA; przezroczystość tylko tam, gdzie jest potrzebna.
- Nie zmieniaj nazw plików po przesłaniu bez aktualizacji odwołań w projekcie.

## Podłączone pliki PNG
1. `grass_ground.png` — podstawowa zielona trawa.
2. `grass_flowers.png` — trawa z kwiatami.
3. `grass_autumn.png` — jesienny wariant trawy, wybierany na części pól.
4. `dirty_ground.png` — ziemia na drogach.
5. `02_dirty_ground.png` — drugi wariant ziemi na ścieżkach.
6. `cobblestone_ground.png` — bruk na przeprawach/mostach.
7. `sand_ground.png` — piasek przy wodzie.
8. `02_sand_ground.png` — drugi wariant piasku.
9. `water_ground.png` — woda i rzeka.
10. `forest_ground.png` — leśne podłoże pod drzewami.
11. `rock_ground.png` — skały i podłoże górskie.

## Integracja
Pliki są wczytywane bezpośrednio przez `scripts/world_renderer.gd`. Test `tests/terrain_visuals_smoke_test.gd` sprawdza istnienie, ładowanie i rozmiar każdej tekstury oraz orientację poziomą gry.

Warianty `02_*` są osobnymi teksturami — nie należy ich usuwać ani łączyć z wersjami podstawowymi.
