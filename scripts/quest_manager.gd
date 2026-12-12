extends Node
## Centralna baza i generator zadań. Definicje są lekkimi danymi; aktywne zadania
## tworzone są dopiero dla mieszkańców/regionów, których gracz faktycznie spotka.

const TARGET_CATALOG_CAPACITY := 50000

var task_templates: Array[Dictionary] = []
var _recent_by_resident: Dictionary = {}

func _ready() -> void:
	_register_builtin_templates()

func _register_builtin_templates() -> void:
	var rows := [
		["gather", "Zbierz {amount} {item}", "Zbieranie", ["jagód", "grzybów", "ziół", "orzechów"], 2, 8],
		["deliver", "Dostarcz {amount} {item} do {place}", "Dostawa", ["desek", "jabłek", "listów", "narzędzi"], 1, 5],
		["repair", "Pomóż naprawić {place}", "Rzemiosło", ["mostek", "warsztat", "płot", "studnię"], 1, 1],
		["discover", "Odszukaj {place}", "Odkrywanie", ["ukrytą polanę", "stary drogowskaz", "leśne źródło"], 1, 1],
		["craft", "Wykonaj {item} dla mieszkańca", "Rzemiosło", ["koszyk", "lampion", "narzędzie", "zabawkę"], 1, 1],
		["help", "Pomóż mieszkańcowi o imieniu {name}", "Społeczne", ["Tedi", "Bóbr", "Sowa", "Wiewiórka"], 1, 1],
		["nature", "Zasadź {amount} {item}", "Przyroda", ["drzewek", "kwiatów", "krzewów"], 2, 6],
		["explore", "Zbadaj okolice: {place}", "Przygoda", ["wzgórza", "strumienia", "starej ścieżki"], 1, 1],
		["trade", "Wymień {item} na potrzebne zapasy", "Handel", ["miód", "jagody", "drewno", "zioła"], 1, 1],
		["chain", "Przygotuj pierwszy etap wyprawy: {place}", "Wieloetapowe", ["wyprawa do kopalni", "wyprawa nad rzekę", "wyprawa przez las"], 1, 1],
		["tedi_apple", "Odbierz przy stanowisku Tedi paczkę: {amount} × {item}", "Pomoc Tedi", ["apple"], 1, 3],
		["tedi_berries", "Odbierz leśną paczkę dla Tedi: {amount} × {item}", "Pomoc Tedi", ["berries"], 2, 5],
		["tedi_mushroom", "Odbierz znalezione zapasy dla Tedi: {amount} × {item}", "Pomoc Tedi", ["mushroom"], 1, 3],
		["tedi_carrot", "Odbierz warzywną paczkę dla Tedi: {amount} × {item}", "Pomoc Tedi", ["carrot"], 1, 3],
		["tedi_nuts", "Odbierz zapasy dla Tedi: {amount} × {item}", "Pomoc Tedi", ["nuts"], 2, 5],
		["tedi_herbs", "Odbierz zioła przygotowane dla Tedi: {amount} × {item}", "Pomoc Tedi", ["herb"], 2, 4],
		["tedi_wood", "Odbierz materiały dla Tedi: {amount} × {item}", "Pomoc Tedi", ["wood"], 2, 5],
		["tedi_stone", "Odbierz kamienie dla Tedi: {amount} × {item}", "Pomoc Tedi", ["stone"], 2, 5]
	]
	for row in rows:
		task_templates.append({
			"id": str(row[0]), "pattern": str(row[1]), "category": str(row[2]),
			"choices": row[3], "min_amount": int(row[4]), "max_amount": int(row[5])
		})

func register_template(definition: Dictionary) -> bool:
	if not definition.has("id") or not definition.has("pattern") or not definition.has("category"):
		return false
	task_templates.append(definition.duplicate(true))
	return true

func get_catalog_count() -> int:
	return task_templates.size()

func generate_task(context: Dictionary = {}, seed_value: int = 0, resident_id: String = "") -> Dictionary:
	if task_templates.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value if seed_value != 0 else randi()
	var category_filter: String = str(context.get("category", ""))
	var eligible: Array[Dictionary] = []
	for template in task_templates:
		if category_filter == "" or str(template.get("category", "")) == category_filter:
			eligible.append(template)
	if eligible.is_empty():
		eligible = task_templates
	var previous_id := str(_recent_by_resident.get(resident_id, ""))
	var excluded_id := str(context.get("exclude_template_id", ""))
	var choices := eligible.filter(func(t: Dictionary) -> bool:
		var template_id := str(t.get("id", ""))
		return template_id != previous_id and template_id != excluded_id
	)
	if not choices.is_empty():
		eligible = choices
	var selected: Dictionary = eligible[rng.randi_range(0, eligible.size() - 1)].duplicate(true)
	var options: Array = selected.get("choices", ["przygodę"])
	var chosen: String = str(options[rng.randi_range(0, options.size() - 1)])
	var amount := rng.randi_range(int(selected.get("min_amount", 1)), int(selected.get("max_amount", 1)))
	var title := str(selected.get("pattern", "Nowe zadanie"))
	title = title.replace("{amount}", str(amount))
	title = title.replace("{item}", chosen)
	title = title.replace("{place}", chosen)
	title = title.replace("{name}", chosen)
	var task_id := "%s_%d" % [str(selected.get("id", "task")), absi(hash("%s:%d" % [resident_id, seed_value]))]
	_recent_by_resident[resident_id] = str(selected.get("id", ""))
	return {
		"id": task_id, "template_id": str(selected.get("id", "")),
		"title": title, "category": str(selected.get("category", "")),
		"resident_id": resident_id, "region_id": str(context.get("region_id", "")),
		"amount": amount, "target": chosen, "status": "available",
		"created_at": Time.get_datetime_string_from_system()
	}

func generate_daily_tasks(residents: Array, day_key: String, region_id: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for resident in residents:
		var resident_id := str(resident)
		var seed_value := absi(hash("%s:%s:%s" % [day_key, region_id, resident_id]))
		result.append(generate_task({"region_id": region_id}, seed_value, resident_id))
	return result
