extends SceneTree

const CLOCK = preload("res://scripts/game_clock.gd")

func _initialize() -> void:
	var clock = CLOCK.new()
	get_root().add_child(clock)
	var now := clock.now_unix()
	var local: Dictionary = clock.get_datetime()
	var expected_minute := int(local.hour) * 60 + int(local.minute)
	if clock.minute_of_day() != expected_minute:
		push_error("Zegar nie zwraca lokalnej godziny urządzenia.")
		quit(1)
		return
	if clock.elapsed_since(now) != 0:
		push_error("Błędny zerowy upływ czasu.")
		quit(1)
		return
	# Test limitu musi być niezależny od clock_guard.json zapisanego
	# w środowisku CI lub pozostałego po wcześniejszym uruchomieniu.
	# Ustawiamy kontrolowany punkt odniesienia zamiast polegać na stanie dysku.
	clock._clock_blocked = false
	clock._high_water_unix = now
	if clock.elapsed_since(now - 90000) != 86400:
		push_error("Limit naliczania nieobecności nie działa.")
		quit(1)
		return
	var local_from_unix: Dictionary = clock.datetime_from_unix(now)
	if int(local_from_unix.hour) != int(local.hour):
		push_error("Konwersja znacznika czasu nie zachowuje lokalnej strefy.")
		quit(1)
		return
	# Sprawdzamy poprawność kalendarzową konwersji Unix. Godot nie
	# odtwarza historycznego DST w get_datetime_dict_from_unix_time().
	var dst_samples := [1774745999, 1774746000, 1792889999, 1792890000]
	for timestamp in dst_samples:
		var wrapped: Dictionary = clock.datetime_from_unix(timestamp)
		var native_local: Dictionary = Time.get_datetime_dict_from_unix_time(timestamp)
		for field in ["year", "month", "day", "hour", "minute", "second"]:
			if int(wrapped[field]) != int(native_local[field]):
				push_error("Konwersja lokalnego czasu nie uwzględnia poprawnie reguł DST.")
				quit(1)
				return
	if clock.elapsed_since(now + 60) != 0:
		push_error("Cofnięcie zegara nie zostało zabezpieczone.")
		quit(1)
		return
	clock.free()
	print("GAME_CLOCK_SMOKE_TEST_OK")
	quit(0)
