class_name CostRow
extends HBoxContainer

# 用元素圖示的數量表示魔力花費，付生命值的法術顯示愛心
@export var icon_size := 28

const MAX_ICONS := 4 # 再多就排不下，改成「數字 + 圖示」
const HEART := preload("res://resources/icons/heart.png")
const MISSING_COLOR := Color(1, 1, 1, 0.25)

var health_cost := 0

func show_cost(spell_info: Dictionary) -> void:
	for child in get_children():
		child.queue_free()
	var mana_cost: Dictionary = spell_info["mana_cost"]
	for element in mana_cost:
		var amount := int(mana_cost[element])
		if amount > MAX_ICONS:
			_add_number(amount).set_meta("needs", [element, amount - 1])
			_add_icon(Elements.get_icon(element)).set_meta("needs", [element, amount - 1])
		else:
			for i in amount:
				_add_icon(Elements.get_icon(element)).set_meta("needs", [element, i])
	health_cost = int(spell_info.get("health_cost", 0))
	for i in health_cost:
		_add_icon(HEART)

func _add_icon(texture: Texture2D) -> Control:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
	return icon

func _add_number(amount: int) -> Control:
	var label := Label.new()
	label.theme_type_variation = &"Outlined"
	label.text = str(amount)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(label)
	return label

# 還不夠的部分變淡，看得出差幾點
func show_available(player: Player) -> void:
	for child in get_children():
		child.modulate = Color.WHITE if _is_available(child, player) else MISSING_COLOR

func _is_available(child: Control, player: Player) -> bool:
	if not child.has_meta("needs"):
		return player.health_component.health > health_cost # 愛心：付完還要活著
	var needs: Array = child.get_meta("needs")
	return player.mana_component.current_mana[needs[0]] > needs[1]
