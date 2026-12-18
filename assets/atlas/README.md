# Ilustracje Atlasu Wiedzy Rudiego

Atlas korzysta z lokalnych plików **PNG i SVG**. Oba formaty są obsługiwane przez resolver i działają offline. Pliki JPG/JPEG nie są używane.

## Standard grafik
- Format: PNG lub SVG.
- Zalecany rozmiar rastrowy: 512 × 512 px (minimum 256 × 256 px).
- Jeden obiekt lub gatunek na plik.
- Bez napisów, ramek, znaków wodnych i podpisów w samym obrazie.
- Spójny styl: przyjazna, czytelna ilustracja przyrodnicza pasująca do kreskówkowego świata gry.
- Obiekt wyśrodkowany, z bezpiecznym marginesem; nie ucinać uszu, ogonów, liści ani innych części.

## Ilustracje obecne w repozytorium

Aktualnie repozytorium zawiera 8 ilustracji SVG:

### Drzewa — `trees/`
- `forest_tree.svg`
- `pine.svg`

### Rośliny — `plants/`
- `berries.svg`
- `flower.svg`

### Grzyby — `mushrooms/`
- `mushroom.svg`

### Ssaki — `mammals/`
- `bobr.svg`
- `lisek.svg`

### Ptaki — `birds/`
- `sowa.svg`

Pozostałe hasła korzystają z ilustracji zastępczych, jeśli resolver ma odpowiedni wariant ogólny, albo z czytelnego pola zastępczego. Nie oznacza to błędu działania Atlasu.

## Nazewnictwo i lokalizacja

Nazwy plików odpowiadają identyfikatorom w `scripts/discovery_knowledge_catalog.gd`. Resolver automatycznie szuka najpierw PNG, a następnie SVG w katalogu kategorii. Obsługiwane katalogi to m.in. `trees/`, `plants/`, `mushrooms/`, `mammals/`, `birds/`, `insects/`, `items/` i `places/`.

## Jak dodać grafikę

1. Umieść PNG lub SVG w odpowiednim katalogu z nazwą odpowiadającą identyfikatorowi hasła.
2. Zatwierdź plik w repozytorium.
3. Godot 4.8 zaimportuje zasób przy imporcie projektu.
4. `scripts/atlas_illustration_manager.gd` automatycznie odnajdzie obraz.
5. Ilustracja pojawi się jako miniatura na liście oraz większy obraz w szczegółach hasła.

Opcjonalne hasło może wskazać własną ścieżkę przez pole `illustration_path`. Ścieżka musi prowadzić do pliku PNG lub SVG wewnątrz `res://assets/atlas/`.

Brak ilustracji nie blokuje gry, odkrywania ani zapisu postępów. W takim przypadku Atlas wyświetla pole zastępcze.
