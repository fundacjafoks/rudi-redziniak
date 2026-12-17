# Terrain — tekstury terenu

W tym folderze umieszczaj tekstury świata gry Rudi Rędziniak.

## Wymagania
- Wyłącznie PNG (nie JPG, JPEG ani SVG).
- Preferowany rozmiar źródłowy: 1024 × 1024 px.
- Widok z góry (top-down), ręcznie malowany styl cartoon/storybook.
- Tekstury podłoża powinny być bezszwowe (seamless/tileable), aby można je było powtarzać bez widocznych łączeń.
- Pełne podłoża: RGB lub RGBA; przezroczystość tylko tam, gdzie jest potrzebna.
- Nie zmieniaj nazw plików po przesłaniu bez aktualizacji odwołań w projekcie.

## Oczekiwane nazwy plików
1. `grass_ground.png` — podstawowa zielona trawa.
2. `grass_flowers.png` — trawa z kwiatami.
3. `grass_autumn.png` — jesienna trawa.
4. `dirt_ground.png` — ziemia i leśne ścieżki.
5. `cobblestone_ground.png` — bruk.
6. `sand_ground.png` — piasek.
7. `water_ground.png` — woda.
8. `forest_floor.png` — leśna ściółka.
9. `rock_ground.png` — kamieniste podłoże.

## Ważne
Samo przesłanie plików do tego folderu nie podłącza ich automatycznie do gry. Każdą teksturę trzeba następnie sprawdzić, zaimportować i podpiąć w rendererze świata Godot oraz zweryfikować w grze.
