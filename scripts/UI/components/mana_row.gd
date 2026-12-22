class_name ManaRow
extends Control

# 一種元素的魔力：圖示加上十格，正在回的那一格會慢慢填滿
@export var mirrored := false

const ICON_SIZE := 28.0
const PIP := Vector2(22, 18)
const GAP := 4.0

var element := "fire"
var icon: Texture2D # 只有 _draw 用到，不留著參考會被釋放而畫成白色方塊
var amount := 0
var max_amount := 10
var progress := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func setup(new_element: String, new_max: int) -> void:
	element = new_element
	icon = Elements.get_icon(element)
	max_amount = new_max
	custom_minimum_size = Vector2(ICON_SIZE + 10 + max_amount * (PIP.x + GAP), ICON_SIZE)
	queue_redraw()

func show_mana(new_amount: int, new_progress: float) -> void:
	# 進度以整像素為單位更新就夠了
	new_progress = snappedf(new_progress, 1.0 / (PIP.x - 4))
	if new_amount != amount or new_progress != progress:
		amount = new_amount
		progress = new_progress
		queue_redraw()

func _draw() -> void:
	var color: Color = Elements.COLORS[element]
	draw_texture_rect(icon, Rect2(_mirror(0, ICON_SIZE), 0, ICON_SIZE, ICON_SIZE), false)
	for i in max_amount:
		var pip := Rect2(_mirror(ICON_SIZE + 10 + i * (PIP.x + GAP), PIP.x), (ICON_SIZE - PIP.y) / 2, PIP.x, PIP.y)
		draw_rect(pip, Color("0b0d1a"))
		var inner := pip.grow(-2)
		if i < amount:
			draw_rect(inner, color)
			draw_rect(Rect2(inner.position, Vector2(inner.size.x, 2)), color.lightened(0.45))
		else:
			draw_rect(inner, Color("1a1f38"))
			if i == amount and progress > 0.0:
				var width := inner.size.x * progress
				draw_rect(Rect2(inner.end.x - width if mirrored else inner.position.x, inner.position.y, width, inner.size.y), color.darkened(0.5))

func _mirror(x: float, width: float) -> float:
	return size.x - x - width if mirrored else x
