# Lisek z Rędzin

Katalog głównej postaci-towarzysza gry „Rudi Rędziniak i Lisek z Rędzin”.

## Plik bazowy

Dodaj zaakceptowaną grafikę do tego katalogu głównego pod dokładną nazwą:

`lisek_baza.png`

## Struktura

- `lisek_baza.png` – wzór bazowy postaci (do dodania).
- `references/` – materiały referencyjne i widoki postaci.
- `sprites/` – przygotowane arkusze graficzne do gry.
- `animations/` – animacje i ich arkusze.
- `portraits/` – portrety, ikony dialogowe i ekspresje.

## Założenia postaci

Lisek jest dwunożnym, antropomorficznym lisem. Zachowuje brązowe futro, zielone oczy, kremowy pyszczek, czarny nos, ciemne końcówki uszu i puszysty ogon. Ma ludzką postawę, gestykulację i mimikę. Wygląd bazowy powinien pozostać spójny we wszystkich animacjach i kostiumach.

## Aktualne wykorzystanie w grze

Plik `lisek_baza.png` jest już używany jako grafika postaci w demonstracyjnej scenie Godot 4. Skrypt `res://scripts/lisek_visual.gd` dodaje tymczasowy ruch proceduralny (postój i kołysanie podczas chodzenia) do pojedynczej grafiki.

To nie jest jeszcze pełny arkusz klatek animacji. Docelowe animacje klatkowe (chodzenie w czterech kierunkach, bezruch i reakcje) wymagają osobnych narysowanych klatek, aby kończyny i ogon poruszały się naturalnie.
