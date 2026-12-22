extends Node

const UNKNOWN_ICON := "res://resources/icons/hidden_spell.png"

var SPELLS: Dictionary = {}

var spell_data: Dictionary = {}
var _icons: Dictionary = {}

func _ready():
	var file := FileAccess.open("res://data/spells.json", FileAccess.READ)
	if file:
		var content := file.get_as_text()
		spell_data = JSON.parse_string(content)
		file.close()
		print("SpellRegistry loaded with %d spells." % spell_data.size())
	else:
		push_error("Failed to load res://data/spells.json")
		
	for spell_name in spell_data.keys():
		var spell_info: Dictionary = spell_data[spell_name]
		var spell_path: String = spell_info.get("scene", "")
		if spell_path == "":
			push_error("Missing 'scene' for spell: %s" % spell_name)
			continue

		var packed_scene = load(spell_path)
		if not packed_scene:
			push_error("Failed to load scene: %s" % spell_path)
			continue

		SPELLS[spell_name] = spell_info

		SPELLS[spell_name]["packed_scene"] = packed_scene


func get_spell_info(spell_name: String) -> Dictionary:
	return SPELLS.get(spell_name, {})

# 玩家可以選的法術；沒有 category 的是由其他法術生成的子法術
func get_spell_list() -> Array[String]:
	var list: Array[String] = []
	for spell_name in SPELLS:
		if SPELLS[spell_name].has("category"):
			list.append(spell_name)
	return list

func get_spells_of(element: String) -> Array[String]:
	return get_spell_list().filter(func(spell_name: String) -> bool: return get_spell_element(spell_name) == element)

func get_spell_element(spell_name: String) -> String:
	var info := get_spell_info(spell_name)
	return info.get("category", info.get("element", ""))

# 每張圖示四周的留白不同，裁到實際內容，顯示大小才會一致
func get_spell_icon(spell_name: String) -> Texture2D:
	if not _icons.has(spell_name):
		var icon := AtlasTexture.new()
		icon.atlas = load(get_spell_info(spell_name).get("icon", UNKNOWN_ICON))
		icon.region = icon.atlas.get_image().get_used_rect()
		_icons[spell_name] = icon
	return _icons[spell_name]
