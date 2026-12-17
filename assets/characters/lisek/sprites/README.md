# Standard sprite'ów Liska

## Etap bieżący: pojedyncza grafika

W pierwszej grywalnej wersji używamy `../lisek_baza.png` jako pojedynczej tekstury. Nie trzeba przygotowywać arkusza ani dzielić obrazu na klatki. Godot ładuje teksturę bezpośrednio jako `Sprite2D`.

Wymagania:
- nie zmieniać oryginalnego `lisek_baza.png`;
- zachować przezroczyste tło, jeśli występuje w pliku źródłowym;
- nie rozciągać postaci niezależnie w poziomie i pionie;
- skalę wyświetlania kontrolować w scenie gry, a nie przez modyfikację pliku źródłowego.

## Etap kolejny: arkusze klatkowe

Arkusz powstanie dopiero z osobno przygotowanych i zaakceptowanych rysunków. Nie wycinamy automatycznie pozornych klatek z pojedynczej pozy bazowej.

Docelowe zestawy do zaprojektowania:
- bezruch;
- chodzenie;
- kierunki ruchu (przód, tył, bok), jeśli będą potrzebne dla kamery i perspektywy gry.

Przed dodaniem arkusza należy zapisać jego rozmiar, liczbę kolumn i wierszy oraz rozmiar pojedynczej klatki. Następnie skonfigurować import w Godot i sprawdzić animację w scenie testowej na komputerze i telefonie.
