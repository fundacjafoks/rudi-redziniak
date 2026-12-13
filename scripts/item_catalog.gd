extends RefCounted
## Wspólny katalog przedmiotów Księgi Rudiego.
## Identyfikatory są stabilne i niezależne od nazw wyświetlanych.

const CATEGORIES := {
	"food": {"name": "Żywność", "icon": "preload("res://assets/ui/icons/food.svg")"},
	"drinks": {"name": "Napoje", "icon": "preload("res://assets/ui/icons/drinks.svg")"},
	"clothing": {"name": "Ubrania", "icon": "preload("res://assets/ui/icons/clothing.svg")"},
	"tools": {"name": "Narzędzia", "icon": "preload("res://assets/ui/icons/tools.svg")"},
	"materials": {"name": "Surowce", "icon": "preload("res://assets/ui/icons/materials.svg")"},
	"plants": {"name": "Rośliny i zioła", "icon": "preload("res://assets/ui/icons/plants.svg")"},
	"furniture": {"name": "Przedmioty użytkowe", "icon": "preload("res://assets/ui/icons/furniture.svg")"},
	"treasures": {"name": "Skarby i kolekcje", "icon": "preload("res://assets/ui/icons/treasures.svg")"},
	"books": {"name": "Dokumenty i książki", "icon": "preload("res://assets/ui/icons/books.svg")"},
	"toys": {"name": "Zabawki i rozrywka", "icon": "preload("res://assets/ui/icons/toys.svg")"},
	"other": {"name": "Pozostałe", "icon": "preload("res://assets/ui/icons/other.svg")"}
}

const ITEMS := {
	"apple": {"name": "Jabłko", "category": "food", "description": "Soczysty owoc. Można go zjeść."},
	"berries": {"name": "Jagody", "category": "food", "description": "Leśne owoce, dobre na małą przekąskę."},
	"mushroom": {"name": "Grzyb", "category": "food", "description": "Leśny grzyb. Przed jedzeniem trzeba rozpoznać, czy jest jadalny."},
	"carrot": {"name": "Marchew", "category": "food", "description": "Warzywo, które można wykorzystać w kuchni."},
	"bread": {"name": "Chleb", "category": "food", "description": "Porcja pieczywa."},
	"bread_loaf": {"name": "Bochenek chleba", "category": "food", "description": "Większa porcja pieczywa."},
	"sandwich": {"name": "Kanapka", "category": "food", "description": "Gotowa przekąska."},
	"soup": {"name": "Zupa", "category": "food", "description": "Ciepły posiłek, który dostarcza także płynów."},
	"nuts": {"name": "Orzechy", "category": "food", "description": "Pożywna przekąska."},
	"water": {"name": "Woda", "category": "drinks", "description": "Pomaga uzupełnić nawodnienie."},
	"wood": {"name": "Drewno", "category": "materials", "description": "Podstawowy surowiec do budowania i rzemiosła."},
	"plank": {"name": "Deska", "category": "materials", "description": "Przetworzone drewno wykorzystywane do budowy."},
	"house_kit": {"name": "Dom — zestaw konstrukcyjny", "category": "furniture", "description": "Zestaw materiałów przygotowany do późniejszego wzniesienia domu."},
		"cottage_kit": {"name": "Zestaw: mała chatka", "category": "furniture", "description": "Materiały do postawienia małej chatki."},
		"shed_kit": {"name": "Zestaw: szopa", "category": "furniture", "description": "Materiały do postawienia szopy."},
		"workshop_kit": {"name": "Zestaw: warsztat", "category": "furniture", "description": "Materiały do postawienia warsztatu."},
		"barn_kit": {"name": "Zestaw: stodoła", "category": "furniture", "description": "Materiały do postawienia stodoły."},
		"coop_kit": {"name": "Zestaw: kurnik", "category": "furniture", "description": "Materiały do postawienia kurnika."},
		"well_kit": {"name": "Zestaw: studnia", "category": "furniture", "description": "Materiały do postawienia studni."},
	"stone": {"name": "Kamień", "category": "materials", "description": "Surowiec przydatny w budowie i wytwarzaniu."},
	"axe": {"name": "Siekiera", "category": "tools", "description": "Podstawowe narzędzie Rudiego do ścinania drzew i rozłupywania drewna. Wymaga wyposażenia. Trwałość: 60 użyć.", "tool": true, "tool_family": "woodcutting", "tier": 1, "tier_name": "Podstawowe", "durability": 60, "repair_cost": {"wood": 1, "stone": 1}, "recipe": {"wood": 2, "stone": 2}, "stackable": false},
	"pickaxe": {"name": "Kilof", "category": "tools", "description": "Służy do rozbijania skał i wydobywania kamienia. Wymaga wyposażenia. Trwałość: 60 użyć.", "tool": true, "tool_family": "mining", "tier": 1, "tier_name": "Podstawowe", "durability": 60, "repair_cost": {"wood": 1, "stone": 1}, "recipe": {"wood": 2, "stone": 3}, "stackable": false},
	"hoe": {"name": "Motyka", "category": "tools", "description": "Spulchnia ziemię i przygotowuje grządki pod uprawy. Wymaga wyposażenia. Trwałość: 60 użyć.", "tool": true, "tool_family": "farming", "tier": 1, "tier_name": "Podstawowe", "durability": 60, "repair_cost": {"wood": 1, "stone": 1}, "recipe": {"wood": 2, "stone": 1}, "stackable": false},
	"sickle": {"name": "Sierp", "category": "tools", "description": "Do ścinania traw, zbóż i zbierania wybranych roślin. Wymaga wyposażenia. Trwałość: 60 użyć.", "tool": true, "tool_family": "harvesting", "tier": 1, "tier_name": "Podstawowe", "durability": 60, "repair_cost": {"wood": 1, "stone": 1}, "recipe": {"wood": 1, "stone": 2}, "stackable": false},
	"fishing_rod": {"name": "Wędka", "category": "tools", "description": "Pozwala łowić ryby w wyznaczonych łowiskach. Wymaga wyposażenia. Trwałość: 60 użyć.", "tool": true, "tool_family": "fishing", "tier": 1, "tier_name": "Podstawowe", "durability": 60, "repair_cost": {"wood": 1, "stone": 1}, "recipe": {"wood": 3, "herb": 1}, "stackable": false},
	"hammer": {"name": "Młotek", "category": "tools", "description": "Narzędzie do naprawiania, montażu i prac konstrukcyjnych. Wymaga wyposażenia. Trwałość: 60 użyć.", "tool": true, "tool_family": "construction", "tier": 1, "tier_name": "Podstawowe", "durability": 60, "repair_cost": {"wood": 1, "stone": 1}, "recipe": {"wood": 2, "stone": 2}, "stackable": false},
	"herb": {"name": "Zioła", "category": "plants", "description": "Rośliny, które można wykorzystać w różnych przepisach."}
}

static func get_item(item_id: String) -> Dictionary:
	return ITEMS.get(item_id, {
		"name": item_id.replace("_", " ").capitalize(),
		"category": "other",
		"description": "Przedmiot odkryty w świecie Rudiego."
	}).duplicate(true)

static func get_category(category_id: String) -> Dictionary:
	return CATEGORIES.get(category_id, CATEGORIES["other"]).duplicate(true)

static func get_tool_ids() -> Array[String]:
	var result: Array[String] = []
	for item_id in ITEMS.keys():
		if bool(ITEMS[item_id].get("tool", false)):
			result.append(str(item_id))
	result.sort()
	return result

static func get_tool_recipes() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item_id in get_tool_ids():
		var item_data: Dictionary = ITEMS[item_id]
		var recipe: Dictionary = item_data.get("recipe", {})
		if recipe.is_empty():
			continue
		result.append({
			"id": str(item_id),
			"name": str(item_data.get("name", item_id)),
			"description": str(item_data.get("description", "")),
			"ingredients": recipe.duplicate(true),
			"output": 1
		})
	return result
