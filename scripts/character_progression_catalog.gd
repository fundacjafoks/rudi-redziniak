extends RefCounted
## Dane RPG. Definicje są oddzielone od logiki, aby można je było rozszerzać bez
## tworzenia osobnych skryptów dla każdego mieszkańca.

const SKILL_XP_THRESHOLDS := [0, 50, 150, 300, 500, 800, 1200, 1700, 2300, 3000]

const CLASS_DEFINITIONS := {
	"explorer": {
		"name": "Odkrywca",
		"description": "Eksploracja, tropienie, podróże i odkrywanie sekretów.",
		"nodes": [
			{"id":"keen_eye","name":"Sokole oko","description":"Łatwiej dostrzegasz ukryte przedmioty i zasoby.","cost":1,"level":1,"requires":[],"effect":{"discovery_bonus":0.05}},
			{"id":"tracker","name":"Tropiciel","description":"Rozpoznajesz ślady i wskazówki w terenie.","cost":1,"level":2,"requires":["keen_eye"],"effect":{"tracking":true}},
			{"id":"field_pack","name":"Lekki ekwipunek","description":"Wyprawy są mniej obciążające.","cost":1,"level":4,"requires":["tracker"],"effect":{"travel_fatigue_multiplier":0.9}},
			{"id":"resource_sense","name":"Zmysł zasobów","description":"Zwiększa szansę znalezienia dodatkowego surowca.","cost":1,"level":6,"requires":["field_pack"],"effect":{"gather_bonus":0.05}},
			{"id":"master_explorer","name":"Mistrz odkryć","description":"Odkrywasz wyjątkowe miejsca i sekrety regionów.","cost":2,"level":9,"requires":["resource_sense"],"effect":{"rare_discovery":true}}
		]
	},
	"sage": {
		"name": "Mędrzec",
		"description": "Wiedza, przyroda, nauka, rzemiosło i rozpoznawanie przedmiotów.",
		"nodes": [
			{"id":"nature_lore","name":"Znawca przyrody","description":"Lepiej rozpoznajesz rośliny i naturalne surowce.","cost":1,"level":1,"requires":[],"effect":{"herbalism_bonus":0.05}},
			{"id":"careful_crafter","name":"Dokładny rzemieślnik","description":"Oszczędniej wykorzystujesz materiały podczas tworzenia.","cost":1,"level":2,"requires":["nature_lore"],"effect":{"craft_material_bonus":0.05}},
			{"id":"analysis","name":"Analiza","description":"Potrafisz rozpoznawać właściwości nieznanych przedmiotów.","cost":1,"level":4,"requires":["careful_crafter"],"effect":{"identify_items":true}},
			{"id":"natural_remedies","name":"Naturalne remedia","description":"Skuteczniej przygotowujesz ziołowe preparaty.","cost":1,"level":6,"requires":["analysis"],"effect":{"herbalism_bonus":0.1}},
			{"id":"great_scholar","name":"Wielki uczony","description":"Odblokowuje zaawansowane receptury i odkrycia.","cost":2,"level":9,"requires":["natural_remedies"],"effect":{"advanced_recipes":true}}
		]
	},
	"friend": {
		"name": "Przyjaciel",
		"description": "Rozmowy, zaufanie, współpraca i rozwój społeczności.",
		"nodes": [
			{"id":"good_listener","name":"Dobry słuchacz","description":"Łatwiej zdobywasz zaufanie mieszkańców.","cost":1,"level":1,"requires":[],"effect":{"friendship_bonus":1}},
			{"id":"encourager","name":"Pocieszyciel","description":"Lepiej wspierasz przyjaciół w trudnych chwilach.","cost":1,"level":2,"requires":["good_listener"],"effect":{"encouragement_bonus":1}},
			{"id":"teamwork","name":"Współpraca","description":"Łatwiej organizujesz wspólne prace i wydarzenia.","cost":1,"level":4,"requires":["encourager"],"effect":{"teamwork":true}},
			{"id":"mentor","name":"Mentor","description":"Możesz skuteczniej szkolić mieszkańców.","cost":1,"level":6,"requires":["teamwork"],"effect":{"training_bonus":0.1}},
			{"id":"community_heart","name":"Serce społeczności","description":"Budujesz silne więzi i odblokowujesz wspólne inicjatywy.","cost":2,"level":9,"requires":["mentor"],"effect":{"community_projects":true}}
		]
	}
}

const SKILL_DEFINITIONS := {
	"gathering":{"name":"Zbieractwo","description":"Zbieranie jagód, ziół i innych zasobów."},
	"mining":{"name":"Górnictwo","description":"Wydobywanie kamienia i rud."},
	"logging":{"name":"Drwalnictwo","description":"Pozyskiwanie drewna."},
	"crafting":{"name":"Rzemiosło","description":"Wytwarzanie i naprawianie przedmiotów."},
	"cooking":{"name":"Gotowanie","description":"Przygotowywanie posiłków."},
	"farming":{"name":"Rolnictwo","description":"Uprawy, sadzenie i zbiory."},
	"herbalism":{"name":"Zielarstwo","description":"Rozpoznawanie i wykorzystywanie roślin."},
	"trading":{"name":"Handel","description":"Kupowanie, sprzedaż i negocjacje."},
	"knowledge":{"name":"Wiedza","description":"Badania, nauka i rozwiązywanie zagadek."},
	"navigation":{"name":"Nawigacja","description":"Orientacja w terenie i planowanie podróży."},
	"communication":{"name":"Komunikacja","description":"Rozmowy, budowanie relacji i współpraca."},
	"care":{"name":"Opieka","description":"Pomaganie mieszkańcom i opieka nad zwierzętami."}
}

const PROFESSION_RANKS := [
	{"rank":1,"name":"Praktykant","required_xp":0},
	{"rank":2,"name":"Czeladnik","required_xp":100},
	{"rank":3,"name":"Fachowiec","required_xp":300},
	{"rank":4,"name":"Mistrz","required_xp":700},
	{"rank":5,"name":"Wielki mistrz","required_xp":1400}
]

const PROFESSION_DEFINITIONS := {
	"generalist":{"name":"Mieszkaniec","category":"general","skills":["communication"],"workplaces":[],"outputs":[]},
	"carpenter":{"name":"Stolarz","category":"craft","skills":["crafting","logging"],"workplaces":["workshop"],"outputs":["planks","furniture"]},
	"blacksmith":{"name":"Kowal","category":"craft","skills":["crafting","mining"],"workplaces":["workshop"],"outputs":["tools","metal_parts"]},
	"stonemason":{"name":"Kamieniarz","category":"craft","skills":["crafting","mining"],"workplaces":["workshop"],"outputs":["stone_blocks"]},
	"potter":{"name":"Garncarz","category":"craft","skills":["crafting"],"workplaces":["workshop"],"outputs":["pottery"]},
	"tailor":{"name":"Krawiec","category":"craft","skills":["crafting"],"workplaces":["workshop","shop"],"outputs":["clothes"]},
	"mechanic":{"name":"Mechanik","category":"craft","skills":["crafting","knowledge"],"workplaces":["workshop"],"outputs":["machine_parts"]},
	"farmer":{"name":"Rolnik","category":"nature","skills":["farming","gathering"],"workplaces":["farm"],"outputs":["food","seeds"]},
	"gardener":{"name":"Ogrodnik","category":"nature","skills":["farming","herbalism"],"workplaces":["farm","garden"],"outputs":["plants","flowers"]},
	"herbalist":{"name":"Zielarz","category":"nature","skills":["herbalism","knowledge"],"workplaces":["herb_shop","clinic","farm"],"outputs":["herbs","remedies"]},
	"beekeeper":{"name":"Pszczelarz","category":"nature","skills":["farming","care"],"workplaces":["farm"],"outputs":["honey","wax"]},
	"forester":{"name":"Leśnik","category":"nature","skills":["logging","navigation"],"workplaces":["forest_station","workshop"],"outputs":["wood","saplings"]},
	"merchant":{"name":"Kupiec","category":"trade","skills":["trading","communication"],"workplaces":["shop","market"],"outputs":["trade_goods"]},
	"shopkeeper":{"name":"Sprzedawca","category":"trade","skills":["trading","communication"],"workplaces":["shop"],"outputs":["trade_goods"]},
	"cook":{"name":"Kucharz","category":"service","skills":["cooking","care"],"workplaces":["inn","kitchen"],"outputs":["meals"]},
	"innkeeper":{"name":"Karczmarz","category":"service","skills":["trading","communication"],"workplaces":["inn"],"outputs":["hospitality"]},
	"teacher":{"name":"Nauczyciel","category":"knowledge","skills":["knowledge","communication"],"workplaces":["school","library","inn"],"outputs":["training"]},
	"librarian":{"name":"Bibliotekarz","category":"knowledge","skills":["knowledge"],"workplaces":["library","shop"],"outputs":["research"]},
	"researcher":{"name":"Badacz","category":"knowledge","skills":["knowledge","herbalism"],"workplaces":["laboratory","library","workshop"],"outputs":["discoveries"]},
	"doctor":{"name":"Lekarz","category":"care","skills":["care","knowledge"],"workplaces":["clinic","inn"],"outputs":["treatment"]},
	"veterinarian":{"name":"Weterynarz","category":"care","skills":["care","knowledge"],"workplaces":["clinic","animal_shelter","farm"],"outputs":["animal_care"]},
	"guide":{"name":"Przewodnik","category":"travel","skills":["navigation","communication"],"workplaces":["inn","travel_post"],"outputs":["guided_tours"]},
	"pilot":{"name":"Pilot","category":"travel","skills":["navigation","knowledge"],"workplaces":["airfield","hangar","inn"],"outputs":["transport"]},
	"builder":{"name":"Budowniczy","category":"craft","skills":["crafting","mining"],"workplaces":["workshop","construction_site"],"outputs":["buildings"]},
	"musician":{"name":"Muzyk","category":"culture","skills":["communication"],"workplaces":["inn","community_hall"],"outputs":["performances"]}
}

const OCCUPATION_ALIASES := {
	"stolarz":"carpenter","budowniczy tam":"builder","inżynier mostów":"builder","garncarz":"potter",
	"zielarz":"herbalist","opiekun warsztatu":"mechanic","piekarz":"cook","cukiernik":"cook",
	"sprzedawca":"shopkeeper","rolnik":"farmer","ogrodnik":"gardener","sadownik":"farmer",
	"florysta":"gardener","opiekun szkółki":"gardener","górnik":"stonemason","kartograf tuneli":"guide",
	"kamieniarz":"stonemason","krawiec":"tailor","kuśnierz":"tailor","projektant ubrań":"tailor",
	"drwal":"forester","leśniczy":"forester","traper":"guide","pszczelarz":"beekeeper","kucharz":"cook",
	"opiekun pasieki":"beekeeper","strażnik szlaku":"guide","zwiadowca":"guide","ratownik":"doctor",
	"lekarz":"doctor","nauczyciel":"teacher","bibliotekarz":"librarian","badacz przyrody":"researcher",
	"handlarz":"merchant","rzemieślnik":"carpenter","muzyk":"musician","mechanik":"mechanic",
	"złota rączka":"mechanic","konstruktor":"builder","zbieracz":"herbalist","kupiec":"merchant",
	"przewodnik":"guide","pocztylion":"guide","strażnik lasu":"forester","rybak":"farmer",
	"ratownik rzeczny":"doctor","budowniczy mostów":"builder","kurier":"guide","opiekun łąki":"gardener",
	"strażnik przyrody":"forester","obserwator przyrody":"researcher","astronom":"researcher","meteorolog":"researcher"
}

static func profession_id_for_occupation(occupation: String) -> String:
	var key := occupation.strip_edges().to_lower()
	return str(OCCUPATION_ALIASES.get(key, "generalist"))

static func profession_definition(profession_id: String) -> Dictionary:
	return PROFESSION_DEFINITIONS.get(profession_id, {"name":"Mieszkaniec","category":"general","skills":["communication"],"workplaces":[],"outputs":[]}).duplicate(true)

static func profession_rank_for_xp(experience: int) -> Dictionary:
	var selected: Dictionary = PROFESSION_RANKS[0]
	for rank_data in PROFESSION_RANKS:
		if experience >= int(rank_data["required_xp"]):
			selected = rank_data
	return selected.duplicate(true)
