# Uniwersalny rig postaci i zwierząt

Skrypt: `scripts/character_rig.gd`

Rig animuje osobne przezroczyste warstwy Sprite2D. Brakująca część jest pomijana, więc ten sam skrypt działa dla ssaków, ptaków i postaci ludzkich.

## Struktura sceny

Dodaj `Node2D` z dołączonym `character_rig.gd`, a jako jego dzieci dodaj — zależnie od gatunku — węzły `Sprite2D` o nazwach:

- `Tułów`
- `Głowa`
- `ŁapaPrzednia`, `ŁapaTylna`
- `NogaPrzednia`, `NogaTylna`
- `Ogon`, `Uszy`
- `SkrzydłoLewe`, `SkrzydłoPrawe`

Nazwy można zmienić przez eksportowane NodePath w Inspektorze. Niepotrzebne części można pominąć.

## Ubrania

Ubranie jest osobnym Sprite2D jako dziecko części ciała, którą ma przykrywać:
- koszulka / kamizelka → dziecko `Tułów`
- czapka → dziecko `Głowa`
- rękawiczki → dzieci odpowiednich łap
- spodnie → dziecko `Tułów` lub odpowiedniej warstwy bioder
- buty → dzieci odpowiednich nóg

Dzięki hierarchii ubranie dziedziczy ruch, obrót i pozycję części ciała. Ustaw kolejność Z-index, aby warstwy poprawnie się nakładały.

## Sterowanie

- Ruch jest pobierany z węzła wskazanego przez `motion_source_path` (domyślnie rodzic).
- `play_jump()` uruchamia podskok.
- `play_motion("fly")` uruchamia machanie skrzydłami.
- Pozostałe stany: `idle`, `walk`, `run`.

## Ważne: przygotowanie grafik

Obecne pliki `*_baza.png` są pojedynczymi obrazami całych postaci. Sam skrypt nie rozdzieli automatycznie pikseli na łapy, nogi, głowę i ogon. Aby uzyskać niezależny ruch i poprawnie zakładać ubrania, każda część musi mieć osobny plik PNG z przezroczystym tłem i właściwym punktem obrotu. Bazowe grafiki pozostają bez zmian i nadal służą jako wzorce wyglądu.
