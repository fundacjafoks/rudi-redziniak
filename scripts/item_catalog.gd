extends RefCounted
## Wspólny katalog przedmiotów Księgi Rudiego.
## Identyfikatory są stabilne i niezależne od nazw wyświetlanych.

const CATEGORIES := {
	"food": {"name": "Żywność", "icon": "🍎"},
	"drinks": {"name": "Napoje", "icon": "💧"},
	"clothing": {"name": "Ubrania", "icon": "🧥"},
	"tools": {"name": "Narzędzia", "icon": "🛠"},
	"materials": {"name": "Surowce", "icon": "🪵"},
	"plants": {"name": "Rośliny i zioła", "icon": "🌿"},
	"furniture": {"name": "Przedmioty użytkowe", "icon": "📦"},
	"treasures": {"name": "Skarby i kolekcje", "icon": "💎"},
	"books": {"name": "Dokumenty i książki", "icon": "📖"},
	"toys": {"name": "Zabawki i rozrywka", "icon": "🧸"},
	"other": {"name": "Pozostałe", "icon": "✨"}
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
	"axe": {"name": "Siekiera", "category": "tools", "description": "Podstawowe narzędzie do ścinania drzew i rozłupywania drewna.", "tool": true, "tier": 1, "durability": 60},
	"pickaxe": {"name": "Kilof", "category": "tools", "description": "Narzędzie do rozbijania skał i wydobywania kamienia.", "tool": true, "tier": 1, "durability": 60},
	"hoe": {"name": "Motyka", "category": "tools", "description": "Narzędzie do spulchniania ziemi i przygotowywania grządek.", "tool": true, "tier": 1, "durability": 60},
	"sickle": {"name": "Sierp", "category": "tools", "description": "Narzędzie do ścinania traw, zbóż i zbierania roślin.", "tool": true, "tier": 1, "durability": 60},
	"fishing_rod": {"name": "Wędka", "category": "tools", "description": "Narzędzie do łowienia ryb w odpowiednich miejscach.", "tool": true, "tier": 1, "durability": 60},
	"hammer": {"name": "Młotek", "category": "tools", "description": "Narzędzie do naprawiania i prac konstrukcyjnych.", "tool": true, "tier": 1, "durability": 60},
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
