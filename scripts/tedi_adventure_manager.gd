extends RefCounted
## Komentarze Myszki Tedi podczas rozmów i eksploracji.
## Treści są niezależne od UI, dzięki czemu można je wykorzystywać w kolejnych zagadkach.

const PERSONALITY_LINES := {
	"spokojny": [
		"Może najpierw spokojnie się zastanówmy. Pośpiech nie zawsze pomaga.",
		"Każdy problem ma rozwiązanie. Czasem trzeba tylko chwilę poszukać."
	],
	"pracowity": [
		"Zamiast długo rozmyślać, przygotujmy plan i zabierzmy się do działania!",
		"Mały krok też przybliża nas do celu. A potem jeszcze jeden!"
	],
	"towarzyski": [
		"Może zapytajmy kogoś jeszcze? Dwie rozmowy są lepsze niż jedna!",
		"Przyjaciele często wiedzą więcej, niż nam się wydaje."
	],
	"ciekawski": [
		"Zaraz, zaraz… a co się stanie, jeśli przyjrzymy się temu z bliska?",
		"To bardzo ciekawe! Chciałabym sprawdzić, skąd to się tutaj wzięło."
	]
}

const OCCUPATION_HINTS := {
	"stolarz": "Może przyda się deska albo coś, czym można połączyć drewniane elementy?",
	"cieśla": "Może przyda się deska albo coś, czym można połączyć drewniane elementy?",
	"ogrodnik": "Rozejrzyjmy się za wodą, nasionami albo odpowiednimi roślinami.",
	"zielarz": "Może ta osoba rozpozna roślinę lub podpowie, jak jej użyć.",
	"kowal": "Zapytajmy, czy da się coś naprawić albo przygotować z metalu.",
	"rybak": "Woda i dobre narzędzie mogą być ważniejsze, niż się wydaje."
}

static func get_dialogue_comment(profile: Dictionary, topic: String = "conversation") -> String:
	var personality := str(profile.get("personality", "ciekawski")).to_lower()
	var occupation := str(profile.get("occupation", "")).to_lower()
	var resident_name := str(profile.get("name", "ten mieszkaniec"))
	if topic == "greeting":
		return "Tedi: O, " + resident_name + "! Dzień dobry! Mam nadzieję, że ma dla nas jakąś ciekawą historię."
	if topic == "quest":
		return "Tedi: Chętnie pomożemy! Tylko zapytajmy dokładnie, czego potrzeba. Nie chcę znowu nosić trzech marchewek, kiedy chodziło o jedną."
	if topic == "puzzle":
		return "Tedi: Przyjrzyjmy się otoczeniu. Czasem rozwiązanie leży tuż pod nosem… albo pod łapką."
	var lines: Array = PERSONALITY_LINES.get(personality, PERSONALITY_LINES["ciekawski"])
	var comment := str(lines[0])
	if OCCUPATION_HINTS.has(occupation):
		comment += " " + str(OCCUPATION_HINTS[occupation])
	return "Tedi: " + comment

static func get_environment_comment(subject: String) -> String:
	match subject:
		"blocked_path":
			return "Tedi: Droga jest zablokowana. Może da się coś naprawić albo znaleźć inną ścieżkę?"
		"strange_object":
			return "Tedi: Ten przedmiot wygląda nietypowo. Obejrzyjmy go dokładniej."
		"plants":
			return "Tedi: Nie zrywajmy wszystkiego! Najpierw sprawdźmy, które rośliny mogą się przydać."
		"water":
			return "Tedi: Woda może nam się przydać. Zobaczmy, czy w pobliżu jest bezpieczne przejście."
		_:
			return "Tedi: Rozejrzyjmy się uważnie. Świat jest pełen małych wskazówek!"

static func get_available_topics() -> Array[Dictionary]:
	return [
		{"id": "conversation", "label": "Co o tym myślisz?"},
		{"id": "puzzle", "label": "Masz pomysł na zagadkę?"},
		{"id": "quest", "label": "Co sądzisz o tym zadaniu?"}
	]
