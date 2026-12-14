extends SceneTree

const DialogueManager = preload("res://scripts/resident_dialogue_manager.gd")

func _initialize() -> void:
    var profile := {
        "name": "Bóbr",
        "occupation": "Stolarz",
        "workplace": "Warsztat",
        "personality": "towarzyski",
        "personality_label": "Towarzyski",
        "backstory": "Lubię budować domy dla sąsiadów."
    }
    var memory := {"personality": "towarzyski", "friendship": 25}
    var activity := "pracuję w warsztacie"
    var expected := {
        "name": "Bóbr",
        "mood": "Mam się dobrze",
        "job": "stolarz",
        "story": "Lubię budować domy"
    }
    for topic in expected.keys():
        var answer := DialogueManager.get_response(str(topic), profile, memory, activity)
        if not answer.to_lower().contains(str(expected[topic]).to_lower()):
            push_error("Nieprawidłowa odpowiedź dialogowa dla tematu: " + str(topic) + " -> " + answer)
            quit(1)
            return
    print("RESIDENT_DIALOGUE_SMOKE_TEST_OK")
    quit(0)
