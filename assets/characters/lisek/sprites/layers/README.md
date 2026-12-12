# Warstwy lisa (segmentacja)

Cialo lisa podzielone na czesci z `../source_psd/lisek_segmentacja.psd`. Plik bazowy `lisek_baza.png` nie jest tu zmieniany.

- `NN_nazwa.png` - warstwy w rozmiarze plotna 1024x1024, pozycje zachowane (zlozone dają postac).
- `_przyciete/` - te same warstwy przyciete do zawartosci.
- `pozycje_warstw.json` - x/y/rozmiar/kolejnosc kazdej warstwy.
- `_rozdzielone/` - dodatkowo wydzielone: ogon, uszy, brwi, oczy, nos, usta. Oczy, brwi, nos i usta to nakladki z automatycznych masek (przyblizone); `head_base.png` ma je nadal namalowane.
- `rozdziel_warstwy.py` - odtwarza `_rozdzielone/` (pillow, numpy, opencv).

Uwaga: ubranie jest wtopione w cialo, a `ear_l`/`eye_l`/`brow_l` to strona lewa NA OBRAZKU, natomiast `left_*` to lewa strona postaci.
