# Ilustracje Atlasu Wiedzy Rudiego

Atlas odczytuje ilustracje lokalnie z PNG. Obrazy są opcjonalne: brak pliku nie powoduje błędu, a karta pokazuje wtedy pole zastępcze.

## Standard grafiki
- Format: PNG, najlepiej z przezroczystym tłem.
- Zalecany rozmiar: 512 × 512 px (minimum 256 × 256 px).
- Jeden obiekt na plik, bez napisów, ramek i znaków wodnych.
- Styl: spójna, czytelna ilustracja przyrodnicza pasująca do kreskówkowego świata gry.
- Obiekt wyśrodkowany, z bezpiecznym marginesem; bez ucinania uszu, ogona, liści itp.
- Nie umieszczać wielu gatunków na jednym obrazie.

## Nazewnictwo
Nazwa pliku odpowiada końcówce identyfikatora hasła w katalogu wiedzy. Przykładowo:
- `resident:dzik` → `mammals/dzik.png`
- `tree:forest_tree` → `trees/forest_tree.png`
- `plant:blueberry` → `plants/blueberry.png`
- `item:branch` → `items/branch.png`
- `place:building` → `places/building.png`

Ilustracje są ładowane przez `scripts/atlas_illustration_manager.gd`. Po dodaniu PNG nie trzeba zmieniać kodu, o ile nazwa odpowiada identyfikatorowi hasła.
