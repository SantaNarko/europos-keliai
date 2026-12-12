extends Node
## Language: Lithuanian (the texts in the code) or English (data/en.json).
## Switch with Lang.set_lang("en" / "lt"); the choice is kept in user://settings.cfg.

const SETTINGS := "user://settings.cfg"
var lang := "lt"
var _tr: Translation


func _ready() -> void:
	_tr = Translation.new()
	_tr.locale = "en"
	var f := FileAccess.open("res://data/en.json", FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if typeof(d) == TYPE_DICTIONARY:
			for k in d:
				# the table keeps "\n" as written in the code
				_tr.add_message(String(k).replace("\\n", "\n"), String(d[k]).replace("\\n", "\n"))
	TranslationServer.add_translation(_tr)
	var cf := ConfigFile.new()
	var saved := ""
	if cf.load(SETTINGS) == OK:
		saved = str(cf.get_value("ui", "lang", ""))
	if saved == "":
		saved = "lt" if OS.get_locale_language() == "lt" else "en"
	set_lang(saved, false)


var world                    # world_data, for city names
var _city_en := {}


## City, airport and port names in the chosen language (the ids stay the same).
func apply_city_names(w = null) -> void:
	if w != null:
		world = w
	if world == null:
		return
	if _city_en.is_empty():
		var f := FileAccess.open("res://data/cities_en.json", FileAccess.READ)
		if f:
			var d = JSON.parse_string(f.get_as_text())
			if typeof(d) == TYPE_DICTIONARY:
				_city_en = d
	for list in [world.cities, world.airports, world.ports]:
		for c in list:
			if not c.has("name_lt"):
				c["name_lt"] = c["name"]
			c["name"] = _city_en.get(c["id"], c["name_lt"]) if lang == "en" else c["name_lt"]


func set_lang(l: String, save := true) -> void:
	lang = l
	TranslationServer.set_locale(l)
	apply_city_names()
	if save:
		var cf := ConfigFile.new()
		cf.load(SETTINGS)
		cf.set_value("ui", "lang", l)
		cf.save(SETTINGS)


func en() -> bool:
	return lang == "en"


## Thousands separator: 12 345 in Lithuanian, 12,345 in English.
func sep() -> String:
	return "," if lang == "en" else " "


## Names that come from game data (cargo, paint, vehicles, achievements).
func name(s: String) -> String:
	if s.begins_with("Keleiviai ("):
		return tr("Keleiviai (%d)") % int(s.get_slice("(", 1))
	return tr(s)
