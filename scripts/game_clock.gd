extends Node
## Centralny zegar lokalny z ochroną przed cofaniem czasu systemowego.
## Znaczniki Unix służą do upływu czasu; konwersja kalendarzowa używa strefy lokalnej OS.

signal minute_changed(minute_of_day: int)
signal day_changed(day_key: String)
signal clock_tampering_detected

const GUARD_PATH := "user://clock_guard.json"
const ROLLBACK_TOLERANCE_SECONDS := 120
const GUARD_SAVE_INTERVAL_SECONDS := 30

var _last_minute: int = -1
var _last_day_key: String = ""
var _high_water_unix: int = 0
var _last_wall_unix: int = 0
var _last_monotonic_msec: int = 0
var _guard_save_accumulator: float = 0.0
var _clock_blocked: bool = false

func _ready() -> void:
	_load_guard()
	var now := now_unix()
	_last_wall_unix = now
	_last_monotonic_msec = Time.get_ticks_msec()
	if _high_water_unix > 0 and now < _high_water_unix - ROLLBACK_TOLERANCE_SECONDS:
		_set_clock_blocked(true)
	elif _high_water_unix == 0:
		_high_water_unix = now
		_save_guard()
	else:
		_high_water_unix = maxi(_high_water_unix, now)
		_save_guard()
	_refresh()

func _process(delta: float) -> void:
	_check_clock_integrity()
	_refresh()
	_guard_save_accumulator += delta
	if _guard_save_accumulator >= GUARD_SAVE_INTERVAL_SECONDS:
		_guard_save_accumulator = 0.0
		_save_guard()

func now_unix() -> int:
	return int(Time.get_unix_time_from_system())

func get_datetime() -> Dictionary:
	# Przy wykrytym cofnięciu utrzymujemy ostatni zaakceptowany moment gry.
	# HUD, zmiana dnia i harmonogramy nie cofają się razem z zegarem urządzenia.
	if _clock_blocked and _high_water_unix > 0:
		return datetime_from_unix(_high_water_unix)
	return Time.get_datetime_dict_from_system()

func datetime_from_unix(timestamp: int) -> Dictionary:
	# Godot 4.x przyjmuje tu wyłącznie timestamp. Dla bieżącego czasu
	# wynik jest zgodny z lokalnym czasem systemowym; DST historycznego
	# znacznika nie da się odtworzyć samym API Time.
	return Time.get_datetime_dict_from_unix_time(timestamp)

func minute_of_day() -> int:
	var now := get_datetime()
	return int(now.hour) * 60 + int(now.minute)

func day_key() -> String:
	# Wszystkie dzienne interakcje i misje korzystają z tego samego
	# okresu 12:00–11:59, aby nie resetowały się osobno o północy.
	return daily_period_key()

func daily_period_key() -> String:
	# Wspólny okres dzienny trwa od 12:00 do 11:59 czasu lokalnego.
	# get_datetime() zwraca zaakceptowany czas, więc cofnięcie zegara nie
	# pozwala ponownie uruchomić dziennego limitu.
	var local_now := get_datetime()
	var year := int(local_now.year)
	var month := int(local_now.month)
	var day := int(local_now.day)
	if int(local_now.hour) < 12:
		day -= 1
		if day < 1:
			month -= 1
			if month < 1:
				month = 12
				year -= 1
			day = _days_in_month(year, month)
	return "%04d-%02d-%02d" % [year, month, day]

func _days_in_month(year: int, month: int) -> int:
	var days := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	if month == 2 and (year % 400 == 0 or (year % 4 == 0 and year % 100 != 0)):
		return 29
	return int(days[clampi(month - 1, 0, 11)])

func time_text() -> String:
	var minute := minute_of_day()
	return "%02d:%02d" % [minute / 60, minute % 60]

func is_time_trusted() -> bool:
	return not _clock_blocked

func get_high_water_unix() -> int:
	return _high_water_unix

func persist_checkpoint() -> void:
	if _clock_blocked:
		return
	_high_water_unix = maxi(_high_water_unix, now_unix())
	_save_guard()

func elapsed_since(timestamp: int, maximum_seconds: int = 86400) -> int:
	if timestamp <= 0 or _clock_blocked:
		return 0
	var now := int(get_high_water_unix())
	if now < timestamp - ROLLBACK_TOLERANCE_SECONDS:
		_set_clock_blocked(true)
		return 0
	return clampi(now - timestamp, 0, maxi(0, maximum_seconds))

func _check_clock_integrity() -> void:
	var wall_now := now_unix()
	var monotonic_now := Time.get_ticks_msec()
	if _last_wall_unix > 0 and _last_monotonic_msec > 0:
		var monotonic_elapsed := maxi(0, int((monotonic_now - _last_monotonic_msec) / 1000))
		var expected_wall := _last_wall_unix + monotonic_elapsed
		if wall_now < expected_wall - ROLLBACK_TOLERANCE_SECONDS or wall_now > expected_wall + ROLLBACK_TOLERANCE_SECONDS:
			# W trakcie jednej sesji porównujemy zegar ścienny z monotonicznym.
			# Duży skok w przód lub w tył blokuje rozliczenia dzienne.
			_set_clock_blocked(true)
	_last_wall_unix = wall_now
	_last_monotonic_msec = monotonic_now

	if _clock_blocked:
		# Po cofnięciu czasu wstrzymujemy tylko rozliczenia zależne od zegara.
		# Odblokowanie następuje dopiero po dogonieniu zapamiętanego maksimum.
		if absi(wall_now - _high_water_unix) <= ROLLBACK_TOLERANCE_SECONDS:
			_clock_blocked = false
	else:
		if wall_now > _high_water_unix:
			_high_water_unix = wall_now

func _set_clock_blocked(value: bool) -> void:
	if value and not _clock_blocked:
		_clock_blocked = true
		clock_tampering_detected.emit()

func _load_guard() -> void:
	if not FileAccess.file_exists(GUARD_PATH):
		return
	var file := FileAccess.open(GUARD_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		_high_water_unix = maxi(0, int(parsed.get("high_water_unix", 0)))

func _save_guard() -> void:
	var file := FileAccess.open(GUARD_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({
		"version": 1,
		"high_water_unix": _high_water_unix
	}))

func _refresh() -> void:
	var minute := minute_of_day()
	var day := day_key()
	if minute != _last_minute:
		_last_minute = minute
		minute_changed.emit(minute)
	if day != _last_day_key:
		_last_day_key = day
		day_changed.emit(day)
