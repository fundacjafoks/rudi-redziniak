extends SceneTree

const QUEST_MANAGER_SCRIPT = preload("res://scripts/quest_manager.gd")

func _initialize() -> void:
	var manager = QUEST_MANAGER_SCRIPT.new()
	manager._register_builtin_templates()
	if manager.get_catalog_count() != 18:
		push_error("Nieprawidłowa liczba wbudowanych szablonów zadań.")
		manager.free()
		quit(1)
		return

	var valid_template := {
		"id": "smoke_custom",
		"pattern": "Przynieś {amount} {item}",
		"category": "Test",
		"choices": ["desek", "", "kamieni", "desek"],
		"min_amount": 3,
		"max_amount": 1
	}
	if not manager.register_template(valid_template):
		push_error("Poprawny szablon zadania nie został zarejestrowany.")
		manager.free()
		quit(1)
		return
	if manager.register_template(valid_template):
		push_error("Katalog przyjął drugi szablon z tym samym identyfikatorem.")
		manager.free()
		quit(1)
		return
	var invalid_template := {
		"id": "smoke_empty",
		"pattern": "Puste zadanie",
		"category": "Test",
		"choices": []
	}
	if manager.register_template(invalid_template):
		push_error("Katalog przyjął szablon bez dostępnych wyborów.")
		manager.free()
		quit(1)
		return

	var generated: Dictionary = manager.generate_task({"category": "Test"}, 12345, "smoke:resident")
	if generated.is_empty() or str(generated.get("template_id", "")) != "smoke_custom":
		push_error("Generator nie wykorzystał poprawnego szablonu.")
		manager.free()
		quit(1)
		return
	if int(generated.get("amount", 0)) != 3 or str(generated.get("target", "")) not in ["desek", "kamieni"]:
		push_error("Generator nie znormalizował zakresu ilości lub listy wyborów.")
		manager.free()
		quit(1)
		return

	manager.free()
	print("QUEST_MANAGER_SMOKE_TEST_OK")
	quit(0)
