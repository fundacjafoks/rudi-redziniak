# Animacje Liska

## Aktualna implementacja

Plik `scripts/lisek_visual.gd` steruje pojedynczą grafiką bazową:
- spokojne, delikatne kołysanie podczas postoju;
- rytmiczny podskok podczas chodzenia;
- subtelne pochylenie zależne od kierunku ruchu;
- płynne przejście między bezruchem i ruchem;
- odwracanie grafiki w poziomie.

Animacja nie rozciąga ani nie deformuje tekstury. Jest to animacja proceduralna całej sylwetki, a nie animacja klatkowa — łapy i ogon nie poruszają się niezależnie.

## Następny etap: pełny sprite sheet

1. Zachować `lisek_baza.png` jako niezmienny wzorzec.
2. Przygotować odrębne, spójne klatki: bezruch, kolejne fazy kroku, obrót i reakcje.
3. Zbudować arkusz sprite'ów i skonfigurować `SpriteFrames` w Godot.
4. Przełączać animacje zależnie od ruchu i kierunku.
5. Sprawdzić czytelność na telefonie oraz w przeglądarce.

Nie tworzymy pozornych klatek przez kopiowanie tej samej pozy. Każda klatka musi przedstawiać rzeczywistą zmianę ułożenia postaci.
