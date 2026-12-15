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
    var starter_options := DialogueManager.get_interaction_options({"friendship": 0})
    var trusted_options := DialogueManager.get_interaction_options({"friendship": 55})
    if starter_options.size() >= trusted_options.size():
        push_error("Tematy rozmów nie odblokowują się wraz z przyjaźnią.")
        quit(1)
        return
    var has_secret := false
    for option in trusted_options:
        if str(option.get("id", "")) == "share_secret":
            has_secret = true
    if not has_secret:
        push_error("Brakuje tematu rozmowy odblokowywanego przy wysokiej przyjaźni.")
        quit(1)
        return

    # Obietnica odwiedzin ma być spełniona przy spotkaniu w ciągu 24 godzin,
    # a spotkanie po terminie powinno oznaczyć ją jako niedotrzymaną.
    var game_state := root.get_node_or_null("GameState")
    var resident_social := root.get_node_or_null("ResidentSocial")
    var game_clock := root.get_node_or_null("GameClock")
    if game_state == null or resident_social == null or game_clock == null:
        push_error("Brakuje autoloadów do testu obietnic odwiedzin.")
        quit(1)
        return
    var promise_resident_id := "smoke:visit_promise"
    var today := str(game_clock.call("day_key"))
    var now := int(game_clock.call("now_unix"))
    var memories: Dictionary = game_state.get("resident_memories")
    memories[promise_resident_id] = {
        "friendship": 20,
        "last_met_day": today,
        "promises": [{"kind": "visit_tomorrow", "status": "pending", "due_unix": now + 3600}]
    }
    game_state.set("resident_memories", memories)
    var on_time_memory: Dictionary = resident_social.call("record_rudi_meeting", promise_resident_id)
    var on_time_promises: Array = on_time_memory.get("promises", [])
    if on_time_promises.is_empty() or str(on_time_promises[0].get("status", "")) != "fulfilled" or int(on_time_memory.get("friendship", 0)) != 25:
        push_error("Wizyta przed upływem 24 godzin nie spełnia obietnicy.")
        quit(1)
        return

    memories = game_state.get("resident_memories")
    memories[promise_resident_id] = {
        "friendship": 20,
        "last_met_day": today,
        "promises": [{"kind": "visit_tomorrow", "status": "pending", "due_unix": now - 1}]
    }
    game_state.set("resident_memories", memories)
    var late_memory: Dictionary = resident_social.call("record_rudi_meeting", promise_resident_id)
    var late_promises: Array = late_memory.get("promises", [])
    if late_promises.is_empty() or str(late_promises[0].get("status", "")) != "broken" or int(late_memory.get("friendship", 0)) != 15:
        push_error("Wizyta po terminie nie oznacza obietnicy jako niedotrzymanej.")
        quit(1)
        return
    memories = game_state.get("resident_memories")
    memories.erase(promise_resident_id)
    game_state.set("resident_memories", memories)

    var joke := DialogueManager.get_response("tell_joke", profile, memory, activity)
    if not joke.to_lower().contains("pośmiać"):
        push_error("Brak odpowiedzi dla interakcji humorystycznej.")
        quit(1)
        return
    print("RESIDENT_DIALOGUE_SMOKE_TEST_OK")
    quit(0)
