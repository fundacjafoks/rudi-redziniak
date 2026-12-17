extends RefCounted
## Deterministyczne imiona mieszkańców. Ten sam seed daje to samo imię.

const SPECIES_NAMES := {
	"wilk": ["Borys", "Aron", "Grey", "Maks", "Rufus", "Bruno", "Fado", "Karmel"],
	"zyrafa": ["Zuzia", "Lila", "Tosia", "Mira", "Klara", "Nela", "Pola"],
	"lis": ["Rudi", "Rudy", "Felek", "Lutek", "Tymek", "Kasztan"],
	"mysz": ["Tedi", "Mela", "Pikuś", "Figa", "Miki", "Kropka"],
	"bobr": ["Bolek", "Tomek", "Dąbek", "Bronek", "Mietek"],
	"borsuk": ["Gucio", "Stefan", "Fryderyk", "Leon", "Tymon"],
	"chomik": ["Pestka", "Orzeszek", "Miluś", "Fistaszek", "Kulka"],
	"dzik": ["Dąb", "Żwirek", "Witek", "Kłapouch", "Tuptuś"],
	"jez": ["Kolczatek", "Igiełka", "Jeżynka", "Tola", "Felek"],
	"kret": ["Krecik", "Ryś", "Kazik", "Łatek", "Mirek"],
	"krolik": ["Fifi", "Kicuś", "Lusia", "Marchewka", "Bunia"],
	"los": ["Łatek", "Bursztyn", "Roch", "Maks", "Jantar"],
	"niedzwiedz": ["Miodun", "Brunon", "Miśko", "Baltazar", "Borys"],
	"rys": ["Rysiek", "Cętek", "Lupo", "Iwo", "Kira"],
	"sarna": ["Sarenka", "Jagna", "Mgiełka", "Róża", "Lena"],
	"sowa": ["Sówek", "Hugo", "Sowa", "Mądra", "Luna"],
	"swinia": ["Pepa", "Chrumek", "Funt", "Balbina", "Prosiaczek"],
	"szop": ["Rysio", "Pestek", "Tuptak", "Fuks", "Kuba"],
	"wiewiorka": ["Orzeszka", "Ruda", "Kitka", "Wiewiórka", "Norka"],
	"wydra": ["Plusk", "Nurt", "Fala", "Mokra", "Bąbel"],
	"zajac": ["Kicaj", "Szarak", "Tuptuś", "Kłapek", "Błysk"],
	"zubr": ["Bizon", "Rogat", "Dąb", "Wąsik", "Borys"]
}

const FALLBACK_NAMES := ["Alek", "Mila", "Tymek", "Nela", "Bruno", "Pola", "Iwo", "Figa"]

static func generate_name(character_id: String, seed_value: int, used_names: Array = []) -> String:
	var species := _species_key(character_id)
	var candidates: Array = SPECIES_NAMES.get(species, FALLBACK_NAMES)
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(seed_value)
	var available: Array = []
	for candidate in candidates:
		if not used_names.has(candidate):
			available.append(candidate)
	if available.is_empty():
		for candidate in FALLBACK_NAMES:
			if not used_names.has(candidate):
				available.append(candidate)
	if available.is_empty():
		return "Mieszkaniec " + str(used_names.size() + 1)
	return str(available[rng.randi_range(0, available.size() - 1)])

static func _species_key(character_id: String) -> String:
	var key := character_id.to_lower()
	if key.begins_with("bobr"):
		return "bobr"
	if key.begins_with("swinia"):
		return "swinia"
	if key == "lisek":
		return "lis"
	if key == "myszka_tedi":
		return "mysz"
	if key == "chomik_europejski":
		return "chomik"
	if key in ["zyrafa", "wilk", "borsuk", "dzik", "jez", "kret", "krolik", "los", "niedzwiedz", "rys", "sarna", "sowa", "szop", "wiewiorka", "wydra", "zajac", "zubr"]:
		return key
	return "inne"


## Słownik nazwisk jest wspólny dla wszystkich gatunków.
## Rodzina otrzymuje nazwisko na podstawie family_id, niezależnie od gatunku.
const SURNAMES := [
	"Leśny", "Polny", "Dębowy", "Brzozowski", "Sosnowy", "Wierzbicki", "Jaworski", "Klonowski",
	"Strumyk", "Potok", "Rzeczny", "Źródlak", "Jagodowy", "Malinowski", "Jeżynowski", "Borowiec",
	"Rędziński", "Rudnicki", "Łąkowy", "Górski", "Dolniak", "Mostowski", "Stawicki", "Młyński",
	"Zielonka", "Kwiatkowski", "Kłos", "Zbożowy", "Słoneczny", "Poranny", "Wieczorek", "Chmurka",
	"Kamienny", "Skalny", "Piaskowski", "Żwirowy", "Miodowy", "Pszczółka", "Woskowy", "Plaster",
	"Srebrnouchy", "Złotogon", "Bystrook", "Szyszkiewicz", "Orzeszkiewicz", "Kasztanowski", "Korytkowski", "Piórkowski",
	"Puchalski", "Skrzydłowski", "Lotny", "Wędrownik", "Cichosz", "Wesołek", "Dobrosz", "Pracowity",
	"Majowy", "Lipowy", "Leszczynowy", "Olszewski", "Topolowy", "Jarzębski", "Bukowski", "Grabowski",
	"Zając", "Borsukowski", "Bobrowski", "Sowiński", "Wydrzyński", "Lisowski", "Myszkowski", "Królikowski",
	"Radosny", "Szumilas", "Leśniczak", "Polanek", "Kalinowski", "Poziomkowy", "Borówka", "Czereśniak",
	"Makowy", "Chabrowy", "Liliowy", "Paprotka", "Mechowicz", "Rosik", "Mglisty", "Tęczowy",
	"Brzask", "Zacharski", "Północny", "Wschodni", "Zachodni", "Południk", "Wiatrowski", "Deszczowy"
]

static func generate_surname(resident_id: String, seed_value: int, family_id: String = "") -> String:
	var stable_key := family_id if not family_id.is_empty() else resident_id
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash("rudi-surname:" + stable_key + ":" + str(seed_value if family_id.is_empty() else 0)))
	return str(SURNAMES[rng.randi_range(0, SURNAMES.size() - 1)])

static func generate_full_name(first_name: String, resident_id: String, seed_value: int, family_id: String = "") -> String:
	return first_name + " " + generate_surname(resident_id, seed_value, family_id)
