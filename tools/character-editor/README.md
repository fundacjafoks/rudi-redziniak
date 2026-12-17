# Uniwersalny Edytor Postaci

Edytor jest narzędziem uruchamianym jako osobna scena Godot 4. Nie jest przypisany do jednej postaci.

## Obsługiwane profile
- Lisek
- Rudi
- Myszka Tedi
- Nowa postać (oraz kolejne profile dodawane w przyszłości)

## Pierwszy etap
- wybór profilu postaci;
- wczytanie poziomego arkusza PNG;
- podział arkusza na równą liczbę klatek;
- podgląd animacji w czasie rzeczywistym;
- ustawienie FPS i nazwy animacji (idle, walk, run, turn, jump, custom);
- zapis konfiguracji profilu w `user://character_editor/`.

## Ważne ograniczenie pierwszej wersji
Konfiguracje są zapisywane lokalnie na urządzeniu, a nie do katalogu projektu GitHub. Eksport gotowych zasobów do projektu, edycja klatek piksel po pikselu, arkusze z wieloma wierszami i animacje z wielu plików będą kolejnymi etapami. Nie modyfikujemy bazowych grafik postaci.

## Uruchomienie w Godot
Otwórz scenę `res://scenes/tools/character_editor.tscn` i uruchom ją jako osobną scenę (F6).
