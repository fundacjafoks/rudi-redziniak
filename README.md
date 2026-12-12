# Rudi Rędziniak

Edukacyjna gra przygodowa Fundacji FOKS tworzona w Godot 4.

## 🎮 Zagraj w demo

**[Otwórz Rudi Rędziniak – wersja przeglądarkowa](https://fundacjafoks.github.io/rudi-redziniak/)**

Demo działa w przeglądarce internetowej. Publikacja jest automatycznie aktualizowana po udanym buildzie GitHub Actions.

## Demo 0.1 – fundament
Pierwszy etap zawiera:
- podstawowy projekt Godot 4 (2D, renderer zgodny z urządzeniami mobilnymi);
- ruch postaci klawiszami WASD lub strzałkami;
- prostą scenę testową;
- mieszkańca z pierwszym zadaniem;
- zebranie jabłka i oddanie go mieszkańcowi;
- lokalny zapis postępu w pliku użytkownika.

## Uruchomienie lokalne
1. Otwórz Godot 4.
2. Wybierz Import.
3. Wskaż plik `project.godot`.
4. Uruchom projekt.

## Sterowanie
- Komputer: WASD / strzałki – ruch, E – interakcja.
- Telefon/tablet: ekranowy pad kierunkowy i przycisk AKCJA.
- Zapis i reset demonstracji są dostępne w panelu gry.

## Architektura
Kod jest dzielony na skrypty i sceny. Kolejne systemy będą wydzielane do modułów korzystających ze wspólnego stanu gry. Rozgrywka podstawowa pozostaje offline.
