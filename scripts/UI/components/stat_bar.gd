class_name StatBar
extends Control

# 像素風血條。扣血時白色的部分會慢一拍才縮短，看得出這一下扣了多少；金色的部分是護盾
@export var fill_color := Color("35b872")
@export var mirrored := false

const BORDER := 4.0
const TRAIL_DELAY := 0.4
const TRAIL_SPEED := 12.0
const SHIELD_COLOR := Color("f7c648")

var max_value := 10.0
var value := 10.0
var trail := 10.0
var trail_delay := 0.0
var shield := 0.0

func set_value(new_value: float) -> void:
	new_value = clampf(new_value, 0.0, max_value)
	if new_value < value:
		trail_delay = TRAIL_DELAY
	else:
		trail = new_value
	value = new_value
	_refresh()

func set_shield(new_shield: float) -> void:
	shield = new_shield
	_refresh()

func _refresh() -> void:
	%Label.text = "%s / %d" % [_format(value), max_value]
	if shield > 0.0:
		%Label.text += "  +%s" % _format(shield)
	queue_redraw()

func _format(number: float) -> String:
	return String.num(number, 1).trim_suffix(".0")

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
	_draw_part(0.0, trail, Color("efe9da"))
	_draw_part(0.0, value, fill_color)
	_draw_part(value, value + shield, SHIELD_COLOR)

# 生命加護盾超過上限時，整條等比縮小才放得下
func _draw_part(from: float, to: float, color: Color) -> void:
	var inner := Rect2(Vector2.ZERO, size).grow(-BORDER)
	var pixels_per_point := inner.size.x / maxf(max_value, value + shield)
	var start := roundf(from * pixels_per_point)
	var width := minf(roundf(to * pixels_per_point), inner.size.x) - start
	if width <= 0.0:
		return
	var left := inner.end.x - start - width if mirrored else inner.position.x + start
	draw_rect(Rect2(left, inner.position.y, width, inner.size.y), color)
	draw_rect(Rect2(left, inner.position.y, width, BORDER), color.lightened(0.35))
