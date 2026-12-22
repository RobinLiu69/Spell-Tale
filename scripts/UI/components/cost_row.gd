class_name CostRow
extends HBoxContainer

# 用元素圖示的數量表示魔力花費
@export var icon_size := 28

const MISSING_COLOR := Color(1, 1, 1, 0.25)

func show_cost(cost: Dictionary) -> void:
	for child in get_children():
		child.queue_free()
	for element in cost:
		for i in int(cost[element]):
			var icon := TextureRect.new()
			icon.texture = Elements.get_icon(element)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.custom_minimum_size = Vector2(icon_size, icon_size)
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon.set_meta("needs", [element, i])
			add_child(icon)

# 還不夠的部分變淡，看得出差幾點
func show_available(mana: Dictionary) -> void:
	for icon in get_children():
		var needs: Array = icon.get_meta("needs")
		icon.modulate = Color.WHITE if mana[needs[0]] > needs[1] else MISSING_COLOR
