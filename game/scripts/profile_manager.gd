extends Node

signal profile_changed

const PROFILE_PATH: String = "user://ace_rushverse_profile.json"

var profile: Dictionary = {
	"display_name": "Rusher",
	"xp": 0,
	"achievements": [],
	"unlocked_cosmetics": ["rush_blue"],
	"equipped_cosmetic": "rush_blue"
}

func _ready() -> void:
	load_profile()

func load_profile() -> void:
	if not FileAccess.file_exists(PROFILE_PATH):
		profile_changed.emit()
		return
	var file := FileAccess.open(PROFILE_PATH, FileAccess.READ)
	if file == null:
		push_warning("ACE RUSHVERSE profile could not be opened.")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		push_warning("ACE RUSHVERSE profile file is invalid; using a fresh profile.")
		return
	profile["display_name"] = str(parsed.get("display_name", "Rusher")).substr(0, 16)
	profile["xp"] = maxi(0, int(parsed.get("xp", 0)))
	profile["achievements"] = _string_array(parsed.get("achievements", []))
	profile["unlocked_cosmetics"] = _string_array(parsed.get("unlocked_cosmetics", ["rush_blue"]))
	if not profile["unlocked_cosmetics"].has("rush_blue"):
		profile["unlocked_cosmetics"].append("rush_blue")
	var requested_cosmetic := str(parsed.get("equipped_cosmetic", "rush_blue"))
	profile["equipped_cosmetic"] = requested_cosmetic if profile["unlocked_cosmetics"].has(requested_cosmetic) else "rush_blue"
	profile_changed.emit()

func save_profile() -> bool:
	var file := FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("ACE RUSHVERSE profile could not be saved.")
		return false
	file.store_string(JSON.stringify(profile, "\t"))
	profile_changed.emit()
	return true

func set_display_name(value: String) -> bool:
	var clean_name := value.strip_edges().substr(0, 16)
	if clean_name.is_empty():
		return false
	profile["display_name"] = clean_name
	return save_profile()

func award_xp(amount: int) -> void:
	if amount <= 0:
		return
	if NetSession.is_online() and not multiplayer.is_server():
		return
	profile["xp"] = maxi(0, int(profile.get("xp", 0)) + amount)
	var unlocked: Array[String] = _string_array(profile.get("unlocked_cosmetics", ["rush_blue"]))
	var total_xp: int = int(profile["xp"])
	if total_xp >= 100 and not unlocked.has("mint_wave"):
		unlocked.append("mint_wave")
	if total_xp >= 250 and not unlocked.has("violet_flash"):
		unlocked.append("violet_flash")
	profile["unlocked_cosmetics"] = unlocked
	save_profile()

func unlock_achievement(achievement_id: String) -> void:
	if achievement_id.is_empty():
		return
	var achievements: Array = profile.get("achievements", [])
	if achievements.has(achievement_id):
		return
	achievements.append(achievement_id)
	profile["achievements"] = achievements
	save_profile()

func equip_cosmetic(cosmetic_id: String) -> bool:
	var unlocked: Array = profile.get("unlocked_cosmetics", [])
	if not unlocked.has(cosmetic_id):
		return false
	profile["equipped_cosmetic"] = cosmetic_id
	return save_profile()

func cycle_cosmetic() -> String:
	var unlocked: Array = profile.get("unlocked_cosmetics", [])
	if unlocked.is_empty():
		return "rush_blue"
	var current_id := str(profile.get("equipped_cosmetic", "rush_blue"))
	var current_index := unlocked.find(current_id)
	var next_index := (current_index + 1) % unlocked.size()
	var next_id := str(unlocked[next_index])
	equip_cosmetic(next_id)
	return next_id

func get_cosmetic_color(cosmetic_id: String) -> Color:
	match cosmetic_id:
		"mint_wave":
			return Color(0.08, 0.85, 0.58)
		"violet_flash":
			return Color(0.62, 0.28, 0.98)
		_:
			return Color(0.08, 0.42, 0.98)

func get_cosmetic_display_name(cosmetic_id: String) -> String:
	match cosmetic_id:
		"mint_wave":
			return "Mint Wave"
		"violet_flash":
			return "Violet Flash"
		_:
			return "Rush Blue"

func get_cosmetic_summary() -> String:
	var cosmetic_id := str(profile.get("equipped_cosmetic", "rush_blue"))
	return "OUTFIT  " + get_cosmetic_display_name(cosmetic_id)

func get_profile_summary() -> String:
	var achievements: Array = profile.get("achievements", [])
	return "%s  |  %d XP  |  %d achievements" % [
		str(profile.get("display_name", "Rusher")),
		int(profile.get("xp", 0)),
		achievements.size()
	]

func _string_array(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for item in value:
			result.append(str(item))
	return result
