extends SceneTree

const TediAdventure = preload("res://scripts/tedi_adventure_manager.gd")

func _initialize() -> void:
	var profile := {"name": "Bóbr", "occupation": "Stolarz", "personality": "pracowity"}
	var conversation := TediAdventure.get_dialogue_comment(profile)
	if not conversation.contains("Tedi:") or not conversation.contains("deska"):
		push_error("Tedi nie dopasowuje komentarza do zawodu mieszkańca.")
		quit(1)
		return
	var puzzle := TediAdventure.get_dialogue_comment(profile, "puzzle")
	if not puzzle.contains("otoczeniu"):
		push_error("Brakuje podpowiedzi Tedi dotyczącej zagadek środowiskowych.")
		quit(1)
		return
	var quest := TediAdventure.get_dialogue_comment(profile, "quest")
	if not quest.contains("marchewek"):
		push_error("Brakuje humorystycznego komentarza Tedi do zadań.")
		quit(1)
		return
	var environment := TediAdventure.get_environment_comment("blocked_path")
	if not environment.contains("naprawić"):
		push_error("Brakuje komentarza Tedi do zablokowanej drogi.")
		quit(1)
		return
	var topics := TediAdventure.get_available_topics()
	if topics.size() < 3:
		push_error("Tedi powinna mieć kilka tematów rozmowy.")
		quit(1)
		return
	print("TEDI_ADVENTURE_SMOKE_TEST_OK")
	quit(0)
