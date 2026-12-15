extends RefCounted
## Tworzy spójny profil mieszkańca: imię i zawód. Ten sam identyfikator
## daje tę samą tożsamość, ale różni mieszkańcy tego samego gatunku mogą
## otrzymać inne imiona i profesje.

const NAME_GENERATOR = preload("res://scripts/name_generator.gd")

const PROFESSIONS := {
	"bobr": [["BUDOWNICZY TAM", "DREWNO"], ["STOLARZ", "DESKI"], ["INŻYNIER MOSTÓW", "BELKI"]],
	"borsuk": [["GARNCARZ", "GLINA"], ["ZIELARZ", "ZIOŁA"], ["OPIEKUN WARSZTATU", "NARZĘDZIA"]],
	"chomik": [["PIEKARZ", "ZIARNO"], ["CUKIERNIK", "MIÓD"], ["SPRZEDAWCA", "BUŁKI"]],
	"dzik": [["ROLNIK", "NASIONA"], ["OGRODNIK", "WARZYWA"], ["SADOWNIK", "JABŁKA"]],
	"jez": [["OGRODNIK", "SADZONKI"], ["FLORYSTA", "KWIATY"], ["OPIEKUN SZKÓŁKI", "ZIEMIA"]],
	"kret": [["GÓRNIK", "SKAŁY"], ["KARTOGRAF TUNELI", "MAPA"], ["KAMIENIARZ", "KAMIENIE"]],
	"krolik": [["KRAWIEC", "MATERIAŁ"], ["KUŚNIERZ", "WŁÓCZKA"], ["PROJEKTANT UBRAŃ", "BARWNIK"]],
	"los": [["DRWAL", "DREWNO"], ["LEŚNICZY", "SADZONKI"], ["TRAPER", "GAŁĘZIE"]],
	"lisek": [["PRZEWODNIK", "MAPA"], ["LEŚNICZY", "SADZONKI"], ["RZEMIEŚLNIK", "DREWNO"]],
	"mysz": [["BIBLIOTEKARZ", "KSIĄŻKI"], ["ZIELARZ", "ZIOŁA"], ["KRAWIEC", "MATERIAŁ"]],
	"niedzwiedz": [["PSZCZELARZ", "MIÓD"], ["KUCHARZ", "JAGODY"], ["OPIEKUN PASIEKI", "KWIATY"]],
	"rys": [["STRAŻNIK SZLAKU", "LUNETA"], ["ZWIADOWCA", "MAPA"], ["RATOWNIK", "APTECZKA"]],
	"sarna": [["ZIELARZ", "ZIOŁA"], ["LEKARZ", "RUMIANEK"], ["OGRODNIK", "MIĘTA"]],
	"sowa": [["NAUCZYCIEL", "KSIĄŻKI"], ["BIBLIOTEKARZ", "KSIĄŻKA"], ["BADACZ PRZYRODY", "NOTATNIK"]],
	"swinia": [["KUCHARZ", "GARNEK"], ["HANDLARZ", "SKRZYNKI"], ["RZEMIEŚLNIK", "NARZĘDZIA"], ["MUZYK", "INSTRUMENT"]],
	"szop": [["MECHANIK", "KOŁO"], ["ZŁOTA RĄCZKA", "KLUCZ"], ["KONSTRUKTOR", "DESKI"]],
	"wiewiorka": [["ZBIERACZ", "ORZECHY"], ["KUPIEC", "ŻOŁĘDZIE"], ["OGRODNIK", "SADZONKI"]],
	"wilk": [["PRZEWODNIK", "MAPA"], ["POCZTYLION", "LIST"], ["STRAŻNIK LASU", "LUNETA"]],
	"wydra": [["RYBAK", "RYBY"], ["RATOWNIK RZECZNY", "LINA"], ["BUDOWNICZY MOSTÓW", "DESKI"]],
	"zajac": [["POCZTYLION", "LISTY"], ["KURIER", "TORBA"], ["ZIELARZ", "ZIOŁA"]],
	"zubr": [["OPIEKUN ŁĄKI", "KWIATY"], ["ROLNIK", "NASIONA"], ["STRAŻNIK PRZYRODY", "WOREK"]],
	"zyrafa": [["OBSERWATOR PRZYRODY", "LORNETKA"], ["ASTRONOM", "MAPA NIEBA"], ["METEOROLOG", "NOTATNIK"]]
}

static func generate_profile(character_id: String, seed_value: int, used_names: Array = []) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(seed_value)
	var name := NAME_GENERATOR.generate_name(character_id, rng.randi(), used_names)
	var species := _species_key(character_id)
	var choices: Array = PROFESSIONS.get(species, [["MIESZKANIEC", "PRZEDMIOTY"]])
	var occupation: Array = choices[rng.randi_range(0, choices.size() - 1)]
	var personality_keys := ["spokojny", "pracowity", "towarzyski", "ciekawski"]
	var personality: String = str(personality_keys[rng.randi_range(0, personality_keys.size() - 1)])
	return {
		"name": name,
		"personality": personality,
		"occupation": str(occupation[0]),
		"work_item": str(occupation[1]),
		"profile_seed": seed_value
	}

static func _species_key(character_id: String) -> String:
	var key := character_id.to_lower()
	if key.begins_with("bobr"):
		return "bobr"
	if key.begins_with("swinia") or key.begins_with("pig_"):
		return "swinia"
	if key in ["chomik", "chomik_europejski"]:
		return "chomik"
	if key in ["lisek", "mysz", "zyrafa", "wilk", "borsuk", "dzik", "jez", "kret", "krolik", "los", "niedzwiedz", "rys", "sarna", "sowa", "szop", "wiewiorka", "wydra", "zajac", "zubr"]:
		return key
	return "inne"
