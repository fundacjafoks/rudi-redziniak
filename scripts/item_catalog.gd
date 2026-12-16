extends RefCounted
## Wspólny katalog przedmiotów Księgi Rudiego.
## Identyfikatory są stabilne i niezależne od nazw wyświetlanych.

const CATEGORIES := {
	"food": {"name": "Żywność", "icon": "res://assets/ui/icons/food.svg"},
	"drinks": {"name": "Napoje", "icon": "res://assets/ui/icons/drinks.svg"},
	"clothing": {"name": "Ubrania", "icon": "res://assets/ui/icons/clothing.svg"},
	"tools": {"name": "Narzędzia", "icon": "res://assets/ui/icons/tools.svg"},
	"materials": {"name": "Surowce", "icon": "res://assets/ui/icons/materials.svg"},
	"plants": {"name": "Rośliny i zioła", "icon": "res://assets/ui/icons/plants.svg"},
	"furniture": {"name": "Przedmioty użytkowe", "icon": "res://assets/ui/icons/furniture.svg"},
	"treasures": {"name": "Skarby i kolekcje", "icon": "res://assets/ui/icons/treasures.svg"},
	"books": {"name": "Dokumenty i książki", "icon": "res://assets/ui/icons/books.svg"},
	"toys": {"name": "Zabawki i rozrywka", "icon": "res://assets/ui/icons/toys.svg"},
	"other": {"name": "Pozostałe", "icon": "res://assets/ui/icons/other.svg"}
}

const ITEMS := {
	"apple": {"name": "Jabłko", "category": "food", "icon": "res://assets/items/apple.png", "description": "Soczysty owoc. Można go zjeść."},
	"berries": {"name": "Jagody", "category": "food", "icon": "res://assets/items/berries.png", "description": "Leśne owoce, dobre na małą przekąskę."},
	"mushroom": {"name": "Grzyb", "category": "food", "icon": "res://assets/items/mushroom.png", "description": "Leśny grzyb. Przed jedzeniem trzeba rozpoznać, czy jest jadalny."},
	"carrot": {"name": "Marchew", "category": "food", "icon": "res://assets/items/carrots.png", "description": "Warzywo, które można wykorzystać w kuchni."},
	"bread": {"name": "Chleb", "category": "food", "icon": "res://assets/items/bread.png", "description": "Porcja pieczywa."},
	"bread_loaf": {"name": "Bochenek chleba", "category": "food", "icon": "res://assets/items/bread_loaf.png", "description": "Większa porcja pieczywa."},
	"sandwich": {"name": "Kanapka", "category": "food", "icon": "res://assets/items/sandwich.svg", "description": "Gotowa przekąska."},
	"soup": {"name": "Zupa", "category": "food", "icon": "res://assets/items/soup.png", "description": "Ciepły posiłek, który dostarcza także płynów."},
	"nuts": {"name": "Orzechy", "category": "food", "icon": "res://assets/items/nuts.svg", "description": "Pożywna przekąska."},
	"water": {"name": "Woda", "category": "drinks", "icon": "res://assets/items/water.png", "description": "Pomaga uzupełnić nawodnienie."},
	"canteen": {"name": "Manierka", "category": "drinks", "icon": "res://assets/items/canteen.jpg", "description": "Pojemnik na wodę przydatny podczas dłuższych wypraw."},
	"first_aid_kit": {"name": "Apteczka pierwszej pomocy", "category": "other", "icon": "res://assets/items/first_aid_kit.jpg", "description": "Zestaw podstawowych materiałów opatrunkowych na wyprawę."},
	"backpack": {"name": "Plecak wyprawowy", "category": "other", "icon": "res://assets/items/backpack.jpg", "description": "Plecak do przenoszenia przedmiotów podczas wypraw."},
	"map": {"name": "Mapa", "category": "books", "icon": "res://assets/items/map.jpg", "description": "Mapa pomagająca odnaleźć drogę i poznawać okolicę."},
	"rope": {"name": "Lina", "category": "materials", "icon": "res://assets/items/rope.jpg", "description": "Zwinięta lina przydatna podczas prac i wypraw."},
	"flashlight": {"name": "Latarka", "category": "other", "icon": "res://assets/items/flashlight.jpg", "description": "Ręczna latarka do oświetlania ciemnych miejsc."},
	"oil_lamp": {"name": "Lampa naftowa", "category": "other", "icon": "res://assets/items/oil_lamp.jpg", "description": "Przenośna lampa zapewniająca światło."},
	"binoculars": {"name": "Lornetka", "category": "other", "icon": "res://assets/items/binoculars.jpg", "description": "Ułatwia obserwowanie zwierząt i odległych miejsc."},
	"compass": {"name": "Kompas", "category": "other", "icon": "res://assets/items/compass.jpg", "description": "Pomaga określić kierunek podczas wędrówki."},
	"magnifying_glass": {"name": "Lupa", "category": "other", "icon": "res://assets/items/magnifying_glass.jpg", "description": "Przyrząd do dokładnego oglądania śladów i znalezisk."},
	"torch": {"name": "Pochodnia", "category": "other", "icon": "res://assets/items/torch.jpg", "description": "Źródło światła przydatne w ciemnych miejscach."},
	"shovel": {"name": "Łopata", "category": "tools", "icon": "res://assets/items/shovel.jpg", "description": "Narzędzie do kopania i przenoszenia ziemi."},
	"seeds": {"name": "Nasiona", "category": "plants", "icon": "res://assets/items/seeds.png", "description": "Nasiona, które można wykorzystać do zakładania upraw."},
	"wood": {"name": "Drewno", "category": "materials", "icon": "res://assets/items/wood.svg", "description": "Podstawowy surowiec do budowania i rzemiosła."},
	"plank": {"name": "Deska", "category": "materials", "icon": "res://assets/items/plank.svg", "description": "Przetworzone drewno wykorzystywane do budowy."},
	"house_kit": {"name": "Dom — zestaw konstrukcyjny", "category": "furniture", "icon": "res://assets/items/house_kit.svg", "description": "Zestaw materiałów przygotowany do późniejszego wzniesienia domu."},
		"cottage_kit": {"name": "Zestaw: mała chatka", "category": "furniture", "icon": "res://assets/items/cottage_kit.svg", "description": "Materiały do postawienia małej chatki."},
		"shed_kit": {"name": "Zestaw: szopa", "category": "furniture", "icon": "res://assets/items/shed_kit.svg", "description": "Materiały do postawienia szopy."},
		"workshop_kit": {"name": "Zestaw: warsztat", "category": "furniture", "icon": "res://assets/items/workshop_kit.svg", "description": "Materiały do postawienia warsztatu."},
		"barn_kit": {"name": "Zestaw: stodoła", "category": "furniture", "icon": "res://assets/items/barn_kit.svg", "description": "Materiały do postawienia stodoły."},
		"coop_kit": {"name": "Zestaw: kurnik", "category": "furniture", "icon": "res://assets/items/coop_kit.svg", "description": "Materiały do postawienia kurnika."},
		"well_kit": {"name": "Zestaw: studnia", "category": "furniture", "icon": "res://assets/items/well_kit.svg", "description": "Materiały do postawienia studni."},
	"stone": {"name": "Kamień", "category": "materials", "icon": "res://assets/items/stone.svg", "description": "Surowiec przydatny w budowie i wytwarzaniu."},
	"axe": {"name": "Siekiera", "category": "tools", "icon": "res://assets/items/axe.png", "description": "Podstawowe narzędzie Rudiego do ścinania drzew i rozłupywania drewna. Wymaga wyposażenia. Trwałość: 60 użyć.", "tool": true, "tool_family": "woodcutting", "tier": 1, "tier_name": "Podstawowe", "durability": 60, "repair_cost": {"wood": 1, "stone": 1}, "recipe": {"wood": 2, "stone": 2}, "stackable": false},
	"pickaxe": {"name": "Kilof", "category": "tools", "icon": "res://assets/items/pickaxe.png", "description": "Służy do rozbijania skał i wydobywania kamienia. Wymaga wyposażenia. Trwałość: 60 użyć.", "tool": true, "tool_family": "mining", "tier": 1, "tier_name": "Podstawowe", "durability": 60, "repair_cost": {"wood": 1, "stone": 1}, "recipe": {"wood": 2, "stone": 3}, "stackable": false},
	"hoe": {"name": "Motyka", "category": "tools", "icon": "res://assets/items/hoe.jpg", "description": "Spulchnia ziemię i przygotowuje grządki pod uprawy. Wymaga wyposażenia. Trwałość: 60 użyć.", "tool": true, "tool_family": "farming", "tier": 1, "tier_name": "Podstawowe", "durability": 60, "repair_cost": {"wood": 1, "stone": 1}, "recipe": {"wood": 2, "stone": 1}, "stackable": false},
	"sickle": {"name": "Sierp", "category": "tools", "icon": "res://assets/items/sickle.svg", "description": "Do ścinania traw, zbóż i zbierania wybranych roślin. Wymaga wyposażenia. Trwałość: 60 użyć.", "tool": true, "tool_family": "harvesting", "tier": 1, "tier_name": "Podstawowe", "durability": 60, "repair_cost": {"wood": 1, "stone": 1}, "recipe": {"wood": 1, "stone": 2}, "stackable": false},
	"fishing_rod": {"name": "Wędka", "category": "tools", "icon": "res://assets/items/fishing_rod.jpg", "description": "Pozwala łowić ryby w wyznaczonych łowiskach. Wymaga wyposażenia. Trwałość: 60 użyć.", "tool": true, "tool_family": "fishing", "tier": 1, "tier_name": "Podstawowe", "durability": 60, "repair_cost": {"wood": 1, "stone": 1}, "recipe": {"wood": 3, "herb": 1}, "stackable": false},
	"hammer": {"name": "Młotek", "category": "tools", "icon": "res://assets/items/hammer.png", "description": "Narzędzie do naprawiania, montażu i prac konstrukcyjnych. Wymaga wyposażenia. Trwałość: 60 użyć.", "tool": true, "tool_family": "construction", "tier": 1, "tier_name": "Podstawowe", "durability": 60, "repair_cost": {"wood": 1, "stone": 1}, "recipe": {"wood": 2, "stone": 2}, "stackable": false},
	"herb": {"name": "Zioła", "category": "plants", "icon": "res://assets/items/herb.svg", "description": "Rośliny, które można wykorzystać w różnych przepisach."}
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
