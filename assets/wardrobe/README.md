# System garderoby — Rudi Rędziniak

## Status

Wdrożony został fundament techniczny garderoby: `scripts/wardrobe_manager.gd`.
Moduł jest dostępny jako autoload `WardrobeManager`.

## Jak działa

- Ubranie jest przezroczystą teksturą PNG przypiętą do konkretnej kości rigu.
- Nakładka dziedziczy ruch i obrót kości, więc może animować się razem z postacią.
- Każdy element ma slot (np. `torso`, `head`, `legs`), ścieżkę kości,
  ścieżkę tekstury, przesunięcie, skalę i warstwę rysowania.
- Zestawy są zapisywane w `user://rudi_wardrobe.json`, niezależnie od zapisu świata.
- Ten sam system obsługuje różne postacie, ale każda definicja ubrania musi
  wskazywać właściwą kość i dopasowaną teksturę konkretnego rigu.

## API

```gdscript
WardrobeManager.register_item("fox_blue_jacket", {
    "slot": "torso",
    "texture": "res://assets/wardrobe/fox/blue_jacket.png",
    "bone_path": "Skeleton2D/hip/torso",
    "offset": Vector2.ZERO,
    "scale": Vector2.ONE,
    "z_index": 20,
    "centered": false
})
WardrobeManager.register_rig("rudi", $Rudi/RudiRig)
WardrobeManager.equip_item("rudi", "fox_blue_jacket")
WardrobeManager.unequip_slot("rudi", "torso")
```

## Ważne ograniczenie zasobów

Obecny strój Rudiego jest częściowo wtopiony w tekstury ciała rigu (m.in.
`torso_clothes.png`). Nie wolno traktować tej tekstury jako osobnego,
wymiennego ubrania ani nakładać drugiej koszuli bez przygotowania czystej
warstwy ciała. Także grafiki innych gatunków są dopasowane do ich własnych
proporcji.

Dlatego nie dodano fikcyjnych ubrań do katalogu i nie podmieniono bazowego
stroju. Następny etap graficzny to przygotowanie czystych masek/warstw Rudiego
oraz pierwszych rzeczywistych tekstur garderoby z zachowaniem przezroczystości,
pozycji i punktów obrotu. Dopiero wtedy należy zarejestrować je w katalogu.
