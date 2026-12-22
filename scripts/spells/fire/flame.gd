extends Sprite2D

# 一小團火，每一團的節奏錯開才不會整排一起動
const FRAME_TIME := 0.09

var time := randf()

func _ready() -> void:
	flip_h = randf() < 0.5
	var full_scale := scale
	scale.y = 0.0
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(self, "scale", full_scale, 0.2)

func _process(delta: float) -> void:
	time += delta
	frame = int(time / FRAME_TIME) % hframes
