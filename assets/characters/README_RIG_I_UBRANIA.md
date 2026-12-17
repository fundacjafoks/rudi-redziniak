# Uniwersalny system postaci — standard antropomorficzny

Wszystkie zwierzęta w grze są postaciami humanoidalnymi: stoją pionowo i mają **dwie nogi oraz dwie ręce/przednie łapy**. Dotyczy to Liska, zająca, bobra, sowy, chomika i wszystkich kolejnych postaci. Gatunek zmienia wygląd, proporcje, uszy, ogon i ewentualne skrzydła — nie podstawowy układ ciała.

## Wspólny układ warstw

Skrypt: `res://scripts/character_rig.gd`

Utwórz nadrzędny `Node2D` z dołączonym skryptem, a jako jego dzieci dodaj przezroczyste warstwy `Sprite2D`:

| Nazwa węzła | Znaczenie |
|---|---|
| `Tulow` | tułów |
| `Glowa` | głowa |
| `RekaLewa`, `RekaPrawa` | dwie ręce / przednie łapy |
| `NogaLewa`, `NogaPrawa` | dwie nogi |
| `Ogon` | opcjonalny ogon |
| `Uszy` | opcjonalne uszy |
| `SkrzydloLewe`, `SkrzydloPrawe` | opcjonalne skrzydła |

Nazwy ścieżek można zmienić w Inspektorze. Brakujące części są pomijane. Każda część powinna mieć punkt obrotu przy stawie (np. u góry nogi), a jej pozycja bazowa powinna odpowiadać pozycji w całej postaci.

## Animacje wspólne

- `idle` — oddychanie i delikatne ruchy,
- `walk` — naprzemienna praca dwóch nóg i dwóch rąk,
- `run` — szybszy krok,
- `jump` — podskok,
- `fly` — machanie skrzydłami.

Wywołania z logiki gry: `$CharacterRig.play_jump()`, `$CharacterRig.play_motion("fly")`, a po zakończeniu lotu `$CharacterRig.play_motion("idle")`.

## Ubrania i dodatki

Element garderoby dodaj jako dziecko części, którą ma przykrywać. Przykłady:
- koszulka / kamizelka → `Tulow`,
- czapka → `Glowa`,
- rękawiczki → odpowiednia ręka,
- spodnie → tułów / warstwa bioder,
- buty → odpowiednia noga.

Ubranie dziedziczy pozycję i obrót części. Zachowaj przezroczyste tło oraz zgodne wymiary i punkt zakotwiczenia.

## Ważne — aktualny stan grafik

Obecne pliki `*_baza.png` są pojedynczymi obrazami całych postaci. Nie da się z nich bezpiecznie uzyskać niezależnego ruchu kończyn samym skryptem. Dlatego bazowe PNG pozostają nietknięte i służą jako wzorce. Dla każdej postaci trzeba przygotować osobne, przezroczyste warstwy części ciała. Do czasu ich przygotowania dotychczasowy pojedynczy sprite nadal działa z animacją proceduralną `character_visual.gd`.

## Dodawanie kolejnego zwierzęcia

1. Dodaj jego plik `nazwa_baza.png` do `assets/characters`.
2. Katalog wykryje go automatycznie.
3. Przygotuj warstwy w tym samym układzie dwóch rąk i dwóch nóg.
4. Dopasuj proporcje i punkty obrotu do gatunku.
5. Ubrania mogą być współdzielonymi zasobami, jeśli pasują rozmiarem i krojem.
