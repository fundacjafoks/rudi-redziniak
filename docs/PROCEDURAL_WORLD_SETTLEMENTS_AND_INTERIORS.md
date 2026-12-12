# Projekt świata proceduralnego: wioski, miasta i wnętrza

Status: projekt architektury do wdrożenia etapami. Ten dokument nie oznacza, że opisane systemy są już zaimplementowane.

## Cel

Świat Rudiego ma być dużym, ciągłym światem 2D doczytywanym sektorami. Podczas podróży gracz odkrywa tereny dzikie, drogi, wioski, miasteczka i miasta. Do wybranych budynków można wejść do osobnych, doczytywanych podlokacji.

## 1. Jednostki świata

- **Sektor (chunk):** podstawowa jednostka generowania i zapisu. Na początku można zachować obecny rozmiar 24 × 16 kafelków, a rozmiar zwiększać po testach wydajności.
- **Kafelek:** pojedyncze pole terenu; jego typ określa wygląd, przechodniość i ewentualne zasoby.
- **Osada:** obiekt świata zajmujący zestaw kafelków w jednym lub kilku sektorach.
- **Podlokacja:** osobna scena/mapa, np. wnętrze domu, sklepu, karczmy lub budynku publicznego.

Sektory są identyfikowane współrzędnymi całkowitymi, np. `chunk_x:chunk_y`. Granice sektorów muszą łączyć się bez szczelin; drogi i rzeki powinny mieć zgodne punkty wyjścia/wejścia po obu stronach granicy.

## 2. Generowanie osad

Generator korzysta z deterministycznego ziarna wyliczanego z identyfikatora świata i współrzędnych sektora. Ponowne wygenerowanie tego samego sektora daje ten sam układ, o ile nie ma zapisanego stanu gracza.

### Typy osad

| Typ | Charakter | Zawartość |
|---|---|---|
| Przysiółek | kilka zabudowań | domy, studnia, małe gospodarstwo |
| Wieś | niewielka zwarta zabudowa | domy, gospodarstwa, sklep lub warsztat, plac |
| Miasteczko | większa osada | rynek, sklepy, karczma, warsztaty, usługi |
| Miasto | kilka dzielnic | rynek, mieszkania, handel, instytucje, miejsca pracy |
| Osada specjalna | funkcja zależna od regionu | kopalnia, port, tartak, stacja lub posterunek |

Liczby budynków i mieszkańców są parametrami generatora, a nie sztywnym limitem globalnym. Obecne 0–2 postacie na dziki sektor nie może ograniczać populacji osad.

### Reguły lokalizacji

1. Osady powstają na odpowiednim terenie: równinach, łąkach, dolinach i w pobliżu źródeł wody.
2. Nie wolno umieszczać zabudowy na rzece, stromych górach, skałach ani w nieprzekraczalnym lesie.
3. Każda osada ma co najmniej jedno połączenie drogowe; mosty zapewniają przejście przez rzeki.
4. Zachowujemy odstępy między większymi osadami, by podróż i odkrywanie miały znaczenie.
5. Generator może tworzyć lokalne warianty zabudowy i nazewnictwa, ale wynik musi być deterministyczny.
6. Przy granicy sektora generator sprawdza sąsiednie sektory, aby nie tworzyć dwóch osad nakładających się na siebie.

## 3. Budynki i wnętrza

Każdy budynek ma trwały `building_id`, typ, położenie, orientację, zestaw cech i opcjonalny identyfikator podlokacji.

Przykładowe typy:
- dom mieszkalny;
- sklep i stragan;
- karczma;
- warsztat;
- biblioteka;
- szkoła;
- urząd i inne budynki publiczne;
- magazyn, młyn, stodoła i obiekty specjalne.

### Wejście i wyjście

- Interakcja przy drzwiach otwiera podlokację przypisaną do budynku.
- Przed przejściem zapisujemy identyfikator sektora, budynku, pozycję Rudiego i kierunek.
- Wnętrze jest ładowane dopiero przy wejściu.
- Drzwi wyjściowe odtwarzają dokładną pozycję na zewnątrz.
- Wnętrze ma własne kolizje, obiekty, postacie i punkty interakcji.
- Budynki wielopiętrowe mogą zawierać kolejne przejścia między piętrami.

### Warianty wnętrz

Wnętrza powstają z kontrolowanych szablonów zależnych od typu i rozmiaru budynku. Generator rozmieszcza pokoje, drzwi, meble i punkty interakcji, sprawdzając, czy pozostają przejścia i dostęp do wyjścia. Nie generujemy losowo nieprzechodnich układów.

## 4. Mieszkańcy i życie osad

- Każdy mieszkaniec ma trwały `resident_id`, dom, zawód, harmonogram i relacje.
- Mieszkaniec jest przypisany do jednej osady i opcjonalnie do miejsca pracy.
- Liczba mieszkańców zależy od wielkości osady; nie obowiązuje limit dzikiego sektora.
- Gdy sektor jest aktywny, postacie mogą poruszać się i wykonywać codzienne czynności.
- Gdy sektor jest poza zasięgiem, symulujemy tylko najważniejsze zmiany w uproszczony sposób; nie utrzymujemy wszystkich NPC jako aktywnych węzłów.
- Mieszkańcy nie mogą pojawiać się w przeszkodach, na wodzie ani w niedostępnych wnętrzach.

## 5. Doczytywanie i wydajność

1. Utrzymuj aktywny sektor Rudiego oraz pierścień sąsiednich sektorów.
2. Generuj kolejny sektor z wyprzedzeniem, gdy Rudi zbliża się do krawędzi aktywnego obszaru.
3. Sektory poza zasięgiem można zwalniać z pamięci po zapisaniu ich zmian.
4. Przy ponownym wejściu odczytaj zapis zamiast losować świat ponownie.
5. Wnętrza ładuj osobno i zwalniaj po wyjściu, jeśli nie są potrzebne.
6. Kolizje twórz tylko dla aktywnych sektorów; przeszkody łącz w większe kształty.
7. Unikaj kosztownego zapisywania całego świata po każdej drobnej zmianie. Zapisuj zmiany sektora i wykonuj okresowy zapis gry.

## 6. Model danych

Przykładowy rekord osady:

```gdscript
{
    "settlement_id": "world_0:chunk_4_2:village_01",
    "name": "Brzozowa Dolina",
    "settlement_type": "village",
    "chunk_id": "4:2",
    "center_cell": [12, 8],
    "road_connections": ["west", "south"],
    "building_ids": ["..."],
    "resident_ids": ["..."],
    "seed": 123456,
    "generation_version": 1
}
```

Przykładowy rekord budynku:

```gdscript
{
    "building_id": "world_0:chunk_4_2:house_03",
    "building_type": "house",
    "cell": [10, 7],
    "interior_id": "interior:house:house_03",
    "owner_resident_id": "resident_...",
    "state": {}
}
```

Przykładowy zapis wejścia do wnętrza powinien zawierać `return_chunk_id`, `return_position`, `building_id` oraz `interior_id`. Dane są przykładowym kontraktem, nie gotowym kodem produkcyjnym.

## 7. Moduły Godot 4 – docelowy podział

- `WorldGenerator` – deterministyczne generowanie sektorów i terenów.
- `ChunkManager` – doczytywanie, aktywacja i zwalnianie sektorów.
- `SettlementGenerator` – wybór miejsca i generowanie osad.
- `RoadNetwork` – łączenie osad i sektorów drogami.
- `BuildingGenerator` – rozmieszczanie budynków.
- `InteriorGenerator` – generowanie wnętrz z walidacją przejść.
- `ResidentManager` – populacja, harmonogramy i uproszczona symulacja poza ekranem.
- `WorldPersistence` – zapis zmian sektorów, osad, budynków i wnętrz.

Moduły powinny korzystać z jednego trwałego identyfikatora świata i wspólnego formatu zapisu. Nie należy mnożyć niezależnych systemów losowania ani duplikować stanu w wielu managerach.

## 8. Kolejność wdrażania

1. Ustabilizować kolizje terenu i sprawdzić je w uruchomionej grze.
2. Naprawić rozmieszczanie mieszkańców na bezpiecznych, dostępnych polach.
3. Wprowadzić współrzędne sektorów i spójne krawędzie map.
4. Dodać `ChunkManager` z doczytywaniem i zapisem odwiedzonych sektorów.
5. Dodać generowanie osad: najpierw małe wioski, potem miasteczka i miasta.
6. Dodać sieć dróg i mostów między osadami.
7. Dodać budynki z interakcją wejścia/wyjścia.
8. Dodać szablony i proceduralne warianty wnętrz.
9. Dodać mieszkańców osad, harmonogramy i miejsca pracy.
10. Testować wydajność i stabilność na Web oraz Androidzie.

## 9. Warunki akceptacji

- Ten sam seed i identyfikator świata dają ten sam sektor oraz osadę.
- Sektory łączą się bez przerw w terenie, rzekach i drogach.
- Wioski i miasta nie są generowane na nieprzechodnim terenie.
- Każdy budynek ma unikalny identyfikator i poprawne wejście.
- Rudi wraca z wnętrza w dokładne miejsce przed drzwiami.
- Zmiany w budynku, wnętrzu, osadzie i sektorze pozostają po wyjściu z gry.
- Populacja osad nie jest ograniczona limitem 0–2 mieszkańców dla dzikich sektorów.
- Odległe sektory i wnętrza nie obciążają stale pamięci.
- Testy headless i eksport Web/Android przechodzą przed uznaniem etapu za ukończony.

## Ważne ograniczenie

To jest specyfikacja architektury. Nie należy oznaczać systemu wiosek, miast, doczytywania sektorów ani wnętrz jako gotowego, dopóki odpowiednie moduły nie zostaną zaimplementowane i przetestowane.
