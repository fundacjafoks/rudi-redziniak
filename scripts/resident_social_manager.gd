extends Node
## Trwała pamięć mieszkańców, relacje, rozmowy i lokalne wydarzenia.

const PERSONALITIES := {
	"spokojny": {"label": "Spokojny", "style": "mówi łagodnie i bez pośpiechu", "greetings": ["Dobrze, że jesteś. Miło na chwilę przystanąć.", "Lubię takie spokojne spotkania."]},
	"pracowity": {"label": "Pracowity", "style": "chętnie opowiada o swojej pracy", "greetings": ["Właśnie planuję kolejne zadanie. Może mi pomożesz?", "Zawsze znajdzie się coś ciekawego do zrobienia."]},
	"towarzyski": {"label": "Towarzyski", "style": "łatwo nawiązuje rozmowę", "greetings": ["Rudi! Świetnie, że jesteś. Co u ciebie słychać?", "Chodź, opowiem ci, co słychać u sąsiadów!"]},
	"ciekawski": {"label": "Ciekawski", "style": "zadaje pytania i interesuje się światem", "greetings": ["Widziałeś coś ciekawego podczas wędrówki?", "Zastanawiam się, co kryje się za następnym wzgórzem."]}
}
const PERSONALITY_KEYS := ["spokojny", "pracowity", "towarzyski", "ciekawski"]
const EVENT_NAMES := ["Sąsiedzki piknik", "Wspólne porządki", "Targ wymiany", "Spacer odkrywców"]
const PERSONAL_HISTORIES := {
	"spokojny": ["Lubię pomagać innym, bo kiedyś sąsiedzi pomogli mojej rodzinie.", "Najlepiej wspominam spokojne dni, gdy cała osada trzymała się razem."],
	"pracowity": ["Od dawna marzę o tym, by moje rzemiosło służyło całej osadzie.", "Nauczyłem się zawodu od bliskich i chcę przekazać tę wiedzę dalej."],
	"towarzyski": ["Wiele zawdzięczam przyjaciołom poznanym podczas wspólnych wypraw.", "Zbieram opowieści mieszkańców i lubię łączyć ludzi."],
	"ciekawski": ["Kiedyś znalazłem tajemniczy ślad i odtąd chcę poznawać świat.", "Zawsze szukam odpowiedzi na pytania o historię naszej okolicy."]
}

func ensure_resident(profile: Dictionary, seed_value: int) -> Dictionary:
	var resident_id := str(profile.get("resident_id", ""))
	if resident_id.is_empty():
		return profile
	var memory: Dictionary = GameState.resident_memories.get(resident_id, {}).duplicate(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(seed_value)
	var personality := str(memory.get("personality", PERSONALITY_KEYS[rng.randi_range(0, PERSONALITY_KEYS.size() - 1)]))
	memory["personality"] = personality
	memory["name"] = str(profile.get("name", memory.get("name", "Mieszkaniec")))
	memory["occupation"] = str(profile.get("occupation", memory.get("occupation", "MIESZKANIEC")))
	var histories: Array = PERSONAL_HISTORIES.get(personality, PERSONAL_HISTORIES["spokojny"])
	if not memory.has("backstory"):
		memory["backstory"] = histories[rng.randi_range(0, histories.size() - 1)]
	profile["backstory"] = str(memory["backstory"])
	memory["meetings"] = int(memory.get("meetings", 0))
	memory["friendship"] = int(memory.get("friendship", 0))
	memory["last_met_day"] = str(memory.get("last_met_day", ""))
	memory["npc_friends"] = memory.get("npc_friends", {})
	memory["story_task"] = memory.get("story_task", {})
	GameState.resident_memories[resident_id] = memory
	var profession_data := CharacterProgressionManager.ensure_resident_profession(resident_id, str(profile.get("occupation", "MIESZKANIEC")))
	profile["profession_id"] = str(profession_data.get("id", "generalist"))
	profile["profession_name"] = str(profession_data.get("name", "Mieszkaniec"))
	profile["profession_rank"] = int(profession_data.get("rank", 1))
	profile["personality"] = personality
	profile["personality_label"] = str(PERSONALITIES.get(personality, PERSONALITIES["spokojny"]).get("label", "Spokojny"))
	profile["friendship"] = int(memory["friendship"])
	return profile

func record_rudi_meeting(resident_id: String) -> Dictionary:
	if resident_id.is_empty():
		return {}
	var memory: Dictionary = GameState.resident_memories.get(resident_id, {}).duplicate(true)
	memory = _resolve_visit_promises_on_meeting(resident_id, memory)
	var today := GameClock.day_key()
	if str(memory.get("last_met_day", "")) != today:
		memory["meetings"] = int(memory.get("meetings", 0)) + 1
		memory["friendship"] = mini(100, int(memory.get("friendship", 0)) + 2)
		StatsManager.record_stat("friendship_points_gained", 2)
		memory["last_met_day"] = today
	GameState.resident_memories[resident_id] = memory
	GameState.save_game()
	return memory


func apply_dialogue_choice(resident_id: String, choice_id: String) -> Dictionary:
	if resident_id.is_empty():
		return {}
	var effects := {
		"compliment": 3,
		"ask_hobby": 2,
		"tell_joke": 2,
		"encourage": 4,
		"share_story": 3,
		"ask_dream": 3,
		"ask_family": 2,
		"share_secret": 4
	}
	var memory: Dictionary = GameState.resident_memories.get(resident_id, {}).duplicate(true)
	var friendship := int(memory.get("friendship", 0))
	var choice_days: Dictionary = memory.get("dialogue_choice_days", {}).duplicate(true)
	var today := GameClock.day_key()
	var delta := int(effects.get(choice_id, 0))
	if str(choice_days.get(choice_id, "")) == today:
		delta = 0
	else:
		choice_days[choice_id] = today
	memory["dialogue_choice_days"] = choice_days
	friendship = clampi(friendship + delta, 0, 100)
	if delta > 0:
		StatsManager.record_stat("friendship_points_gained", delta)
	memory["friendship"] = friendship
	var history: Array = memory.get("dialogue_history", []).duplicate(true)
	history.append({"choice": choice_id, "day": GameClock.day_key(), "delta": delta})
	while history.size() > 20:
		history.pop_front()
	memory["dialogue_history"] = history
	memory["last_dialogue_choice"] = choice_id
	if delta > 0:
		CharacterProgressionManager.add_skill_experience("rudi", "communication", 5)
	GameState.resident_memories[resident_id] = memory
	GameState.save_game()
	return {"friendship": friendship, "delta": delta, "memory": memory}

func make_visit_promise(resident_id: String) -> Dictionary:
	if resident_id.is_empty():
		return {"ok": false, "message": "Nie udało się złożyć obietnicy."}
	var memory: Dictionary = GameState.resident_memories.get(resident_id, {}).duplicate(true)
	var promises: Array = memory.get("promises", []).duplicate(true)
	for promise in promises:
		if str(promise.get("kind", "")) == "visit_tomorrow" and str(promise.get("status", "")) == "pending":
			return {"ok": false, "message": "Masz już wobec mnie obietnicę odwiedzin. Pamiętam o niej!"}
	var now := int(GameClock.now_unix())
	promises.append({
		"id": "visit_%s_%d" % [resident_id, now],
		"kind": "visit_tomorrow",
		"text": "Odwiedzić mnie w ciągu następnych 24 godzin.",
		"created_unix": now,
		"due_unix": now + 86400,
		"status": "pending"
	})
	memory["promises"] = promises
	GameState.resident_memories[resident_id] = memory
	GameState.save_game()
	return {"ok": true, "message": "Zapamiętam! Czekam na twoją wizytę w ciągu następnych 24 godzin."}

func get_pending_promises(resident_id: String) -> Array:
	var memory: Dictionary = GameState.resident_memories.get(resident_id, {})
	var pending: Array = []
	for promise in memory.get("promises", []):
		if str(promise.get("status", "")) == "pending":
			pending.append(promise.duplicate(true))
	return pending

func _resolve_visit_promises_on_meeting(resident_id: String, memory: Dictionary) -> Dictionary:
	var promises: Array = memory.get("promises", []).duplicate(true)
	var now := int(GameClock.now_unix())
	var changed := false
	var friendship := int(memory.get("friendship", 0))
	for index in range(promises.size()):
		var promise: Dictionary = promises[index]
		if str(promise.get("kind", "")) != "visit_tomorrow" or str(promise.get("status", "")) != "pending":
			continue
		var due := int(promise.get("due_unix", 0))
		if now < due:
			continue
		if now <= due + 86400:
			promise["status"] = "fulfilled"
			promise["resolved_unix"] = now
			friendship = mini(100, friendship + 5)
			memory["promise_feedback"] = "Dziękuję, że dotrzymałeś obietnicy odwiedzin! To wiele dla mnie znaczy."
		else:
			promise["status"] = "broken"
			promise["resolved_unix"] = now
			friendship = maxi(0, friendship - 5)
			memory["promise_feedback"] = "Szkoda, że nie udało ci się dotrzymać obietnicy. Mam nadzieję, że następnym razem będzie inaczej."
		promises[index] = promise
		changed = true
	if changed:
		memory["promises"] = promises
		memory["friendship"] = friendship
	return memory

func get_rudi_dialogue(profile: Dictionary) -> String:
	var resident_id := str(profile.get("resident_id", ""))
	var memory: Dictionary = GameState.resident_memories.get(resident_id, {})
	var personality := str(memory.get("personality", profile.get("personality", "spokojny")))
	var data: Dictionary = PERSONALITIES.get(personality, PERSONALITIES["spokojny"])
	var greetings: Array = data.get("greetings", ["Witaj!"])
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash("%s:%s:%d" % [resident_id, GameClock.day_key(), int(memory.get("meetings", 0))]))
	var greeting := str(greetings[rng.randi_range(0, greetings.size() - 1)])
	var friendship := int(memory.get("friendship", 0))
	if friendship >= 30:
		greeting = "Przyjacielu, " + greeting.to_lower()
	elif int(memory.get("meetings", 0)) > 1:
		greeting = "Miło znów cię widzieć! " + greeting
	return greeting

func record_npc_conversation(first_id: String, second_id: String) -> void:
	if first_id.is_empty() or second_id.is_empty() or first_id == second_id:
		return
	_update_npc_friendship(first_id, second_id)
	_update_npc_friendship(second_id, first_id)

func _update_npc_friendship(owner_id: String, friend_id: String) -> void:
	var memory: Dictionary = GameState.resident_memories.get(owner_id, {}).duplicate(true)
	var friends: Dictionary = memory.get("npc_friends", {}).duplicate(true)
	friends[friend_id] = mini(100, int(friends.get(friend_id, 0)) + 1)
	memory["npc_friends"] = friends
	GameState.resident_memories[owner_id] = memory

func get_npc_exchange(first_name: String, second_name: String, first_personality: String, second_personality: String) -> Dictionary:
	var first_data: Dictionary = PERSONALITIES.get(first_personality, PERSONALITIES["spokojny"])
	var second_data: Dictionary = PERSONALITIES.get(second_personality, PERSONALITIES["spokojny"])
	var first_lines: Array = first_data.get("greetings", ["Witaj!"])
	var second_lines: Array = second_data.get("greetings", ["Dzień dobry!"])
	return {
		"first": first_name + ": " + str(first_lines[0]),
		"second": second_name + ": " + str(second_lines[0])
	}

func get_region_event(region_id: String, day_key: String) -> Dictionary:
	if region_id.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash("resident-event:%s:%s" % [region_id, day_key]))
	return {"id": "%s:%s" % [region_id, day_key], "name": EVENT_NAMES[rng.randi_range(0, EVENT_NAMES.size() - 1)], "time": "17:00–19:00", "description": "Mieszkańcy spotykają się, by wspólnie spędzić czas i pomóc sąsiadom."}

func get_story_task(profile: Dictionary) -> Dictionary:
	var resident_id := str(profile.get("resident_id", ""))
	if resident_id.is_empty():
		return {}
	var memory: Dictionary = GameState.resident_memories.get(resident_id, {}).duplicate(true)
	var task: Dictionary = memory.get("story_task", {})
	if task.is_empty():
		var job := str(profile.get("occupation", "mieszkaniec")).to_lower()
		var item := str(profile.get("work_item", "potrzebnych materiałów")).to_lower()
		task = {"id": "story_" + resident_id, "title": "Pomóż " + str(profile.get("name", "mieszkańcowi")), "description": str(memory.get("backstory", "Chcę opowiedzieć ci moją historię.")) + " Jako " + job + " potrzebuję " + item + ". Pomóż mi zdobyć potrzebne zapasy, a opowiem ci więcej.", "status": "available", "resident_id": resident_id, "kind": "profession_story"}
		memory["story_task"] = task
		GameState.resident_memories[resident_id] = memory
		GameState.save_game()
	return task.duplicate(true)
