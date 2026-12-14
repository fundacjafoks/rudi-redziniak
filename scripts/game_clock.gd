extends Node
## Centralny zegar lokalny dla PC, Androida i Web. Nie wymaga internetu.

signal minute_changed(minute_of_day: int)
signal day_changed(day_key: String)

var _last_minute: int = -1
var _last_day_key: String = ""

func _ready() -> void:
	_refresh()

func _process(_delta: float) -> void:
	_refresh()

func now_unix() -> int:
	return int(Time.get_unix_time_from_system())

func get_datetime() -> Dictionary:
	return Time.get_datetime_dict_from_system()

func datetime_from_unix(timestamp: int) -> Dictionary:
	# Godot konwertuje znacznik Unix na UTC; dodajemy bieżące przesunięcie
	# lokalnej strefy urządzenia, aby harmonogramy działały według czasu lokalnego.
	var local_now := get_datetime()
	var utc_now := Time.get_datetime_dict_from_unix_time(now_unix())
	var local_seconds := int(local_now.hour) * 3600 + int(local_now.minute) * 60 + int(local_now.second)
	var utc_seconds := int(utc_now.hour) * 3600 + int(utc_now.minute) * 60 + int(utc_now.second)
	var offset := local_seconds - utc_seconds
	if offset > 43200:
		offset -= 86400
	elif offset < -43200:
		offset += 86400
	return Time.get_datetime_dict_from_unix_time(timestamp + offset)

func minute_of_day() -> int:
	var now := get_datetime()
	return int(now.hour) * 60 + int(now.minute)

func day_key() -> String:
	var now := get_datetime()
	return "%04d-%02d-%02d" % [now.year, now.month, now.day]

func time_text() -> String:
	var minute := minute_of_day()
	return "%02d:%02d" % [minute / 60, minute % 60]

func elapsed_since(timestamp: int, maximum_seconds: int = 86400) -> int:
	if timestamp <= 0:
		return 0
	# Cofnięcie zegara systemowego nie nalicza ujemnego czasu.
	# Długa nieobecność jest ograniczona do 24 godzin na jedno wznowienie.
	return clampi(now_unix() - timestamp, 0, maxi(0, maximum_seconds))

func _refresh() -> void:
	var minute := minute_of_day()
	var day := day_key()
	if minute != _last_minute:
		_last_minute = minute
		minute_changed.emit(minute)
	if day != _last_day_key:
		_last_day_key = day
		day_changed.emit(day)
