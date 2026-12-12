# Animacje Liska

## Aktualna implementacja

Plik `scripts/lisek_visual.gd` animuje pojedynczy obraz bazowy:
- subtelne kołysanie podczas postoju;
- delikatny podskok i przechylenie podczas ruchu.

To animacja proceduralna całej grafiki, a nie animacja klatkowa. Nie porusza niezależnie łapami ani ogonem.

## Plan rozwoju

1. Zachować pojedynczą grafikę jako działający wariant podstawowy.
2. Przygotować osobne rysunki klatek ruchu, bez zmieniania wzorca postaci.
3. Zbudować arkusz sprite'ów i skonfigurować `SpriteFrames` w Godot.
4. Dodać przełączanie bezruch/chodzenie oraz kierunków.
5. Sprawdzić czytelność animacji przy docelowej skali na ekranie telefonu.

Nie wpisujemy fikcyjnych klatek do arkusza i nie generujemy animacji przez kopiowanie tej samej pozy. Jakość i spójność postaci są ważniejsze niż liczba klatek.
