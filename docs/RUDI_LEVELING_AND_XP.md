# System poziomów i doświadczenia Rudiego

Status: zatwierdzone założenie projektowe; implementacja wymaga osobnego etapu.

## Zasada wzrostu XP

Wymagane doświadczenie na każdy kolejny poziom rośnie trzykrotnie względem progu poprzedniego poziomu.

Przykładowa krzywa, przy bazowym progu 100 XP:

| Awans | XP potrzebne od poprzedniego poziomu | Łączne XP od początku |
|---|---:|---:|
| Poziom 1 → 2 | 100 | 100 |
| Poziom 2 → 3 | 300 | 400 |
| Poziom 3 → 4 | 900 | 1 300 |
| Poziom 4 → 5 | 2 700 | 4 000 |
| Poziom 5 → 6 | 8 100 | 12 100 |
| Poziom 6 → 7 | 24 300 | 36 400 |

Wzór:
- próg awansu z poziomu 1 na 2: `BASE_XP = 100`;
- próg kolejnego awansu: `XP_FOR_NEXT_LEVEL = BASE_XP * 3^(current_level - 1)`;
- łączne XP wymagane do osiągnięcia poziomu to suma progów wszystkich wcześniejszych awansów.

Wartość bazowa 100 XP jest parametrem startowym do strojenia balansu; najważniejszą ustaloną regułą jest mnożnik ×3 dla każdego następnego progu. XP zdobyte ponad próg awansu przechodzi na kolejny poziom. Jeśli jedno zdarzenie da wystarczająco dużo XP, system powinien obsłużyć kilka awansów w jednej aktualizacji.

## Punkty umiejętności

- Rudi otrzymuje punkt umiejętności co 3 zdobyte poziomy.
- Punkty można wydawać w trzech drzewkach:
  1. **Odkrywca** – eksploracja, orientacja, znajdowanie miejsc i skarbów.
  2. **Mędrzec** – wiedza, przyroda, zwierzęta i rzemiosło.
  3. **Przyjaciel** – relacje, rozmowy, pomoc i współpraca.
- Umiejętności mogą wymagać wcześniejszego odblokowania oraz minimalnego poziomu.
- Gracz może rozwijać więcej niż jedno drzewko; wybór specjalizacji nie blokuje pozostałych na stałe.

## Źródła doświadczenia

XP powinno być przyznawane za wartościowe działania, m.in.:
- kończenie zadań i wątków fabularnych;
- odkrywanie nowych sektorów, osad i podlokacji;
- pierwsze odkrycia w encyklopedii świata i zwierząt;
- pomaganie mieszkańcom i rozwijanie relacji;
- poznawanie nowych aktywności i opanowywanie rzemiosła.

Powtarzalne, łatwe czynności nie mogą zapewniać nieograniczonego XP. Należy stosować limity za pierwsze odkrycie, malejące nagrody lub dzienne ograniczenia tam, gdzie grozi farmienie.

## Wymagania techniczne

- Przechowywać poziom, bieżące XP, całkowite zdobyte XP i wydane punkty umiejętności w trwałym zapisie gry.
- XP przyznawać przez jeden centralny interfejs, aby zadania, eksploracja i relacje nie implementowały własnych liczników.
- Zachować nadwyżkę XP po awansie.
- Sprawdzać wielokrotne awanse po jednorazowej dużej nagrodzie.
- Testować granice progów, zapis/odczyt oraz migrację starszych zapisów.
- Nie ustalać maksymalnego poziomu bez osobnej decyzji projektowej.

## Uwaga balansowa

Mnożnik ×3 tworzy bardzo szybką krzywą wzrostu. Przed wydaniem należy przetestować tempo zdobywania XP w pierwszych kilkunastu poziomach i dostroić bazowy próg oraz nagrody, nie zmieniając zatwierdzonej zasady potrajania kolejnego progu.
