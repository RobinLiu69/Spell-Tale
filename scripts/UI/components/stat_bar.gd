class_name StatBar
extends Control

# 像素風血條。扣血時白色的部分會慢一拍才縮短，看得出這一下扣了多少
@export var fill_color := Color("35b872")
@export var mirrored := false

const BORDER := 4.0
const TRAIL_DELAY := 0.4
const TRAIL_SPEED := 12.0

var max_value := 10.0
var value := 10.0
var trail := 10.0
var trail_delay := 0.0

func set_value(new_value: float) -> void:
	new_value = clampf(new_value, 0.0, max_value)
	if new_value < value:
		trail_delay = TRAIL_DELAY
	else:
		trail = new_value
	value = new_value
	%Label.text = "%s / %d" % [String.num(value, 1).trim_suffix(".0"), max_value]
	queue_redraw()

func _process(delta: float) -> void:
	if trail <= value:
		return
	trail_delay -= delta
	if trail_delay <= 0.0:
		trail = maxf(value, trail - TRAIL_SPEED * delta)
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0b0d1a"))
	draw_rect(Rect2(Vector2.ZERO, size).grow(-BORDER), Color("1a1f38"))
	_draw_part(trail, Color("efe9da"))
	_draw_part(value, fill_color)

func _draw_part(amount: float, color: Color) -> void:
	var inner := Rect2(Vector2.ZERO, size).grow(-BORDER)
	var width := roundf(inner.size.x * amount / max_value)
	if width <= 0.0:
		return
	var left := inner.end.x - width if mirrored else inner.position.x
	draw_rect(Rect2(left, inner.position.y, width, inner.size.y), color)
	draw_rect(Rect2(left, inner.position.y, width, BORDER), color.lightened(0.35))
