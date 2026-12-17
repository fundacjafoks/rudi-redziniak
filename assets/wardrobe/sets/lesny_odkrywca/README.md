# Pierwszy zestaw Rudiego: Leśny Odkrywca

## Projekt zestawu

- Górna część: głęboka leśna zieleń, z zachowaniem cieni i faktury oryginalnej koszuli.
- Dolna część: ciemny grafit z chłodnym granatowym tonem.
- Krawat: usuwany z warstwy źródłowej; nie zmieniamy pyska ani futra.
- Ręce, stopy, ogon i głowa zachowują bazową grafikę.

To pierwszy wariant kolorystyczny oparty na istniejących warstwach Rudiego. Nie udaje osobnych modeli kurtki i koszulki — obecna baza nie ma jeszcze czystych masek pozwalających wiarygodnie rozdzielić te części garderoby.

## Budowanie podglądu i rigu

W katalogu głównym repozytorium:

```bash
python3 -m pip install pillow numpy opencv-python-headless
python3 assets/wardrobe/sets/lesny_odkrywca/build.py
```

Wyniki:
- `build/wardrobe/lesny_odkrywca_preview.png` — złożony podgląd całej postaci.
- `assets/characters/lisek/animations/rig/lisek_rig_lesny_odkrywca.tscn` — osobna scena rigu.
- `assets/characters/lisek/animations/rig/tekstury_lesny_odkrywca/` — tekstury wariantu.

Wariant jest generowany obok obecnego rigu. Nie podmienia domyślnego wyglądu Rudiego ani jego bazowych grafik. Najpierw należy obejrzeć podgląd i sprawdzić animacje; dopiero zaakceptowany wariant można podłączyć do szafy w grze.
