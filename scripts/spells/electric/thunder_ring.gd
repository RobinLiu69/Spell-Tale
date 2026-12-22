class_name ThunderRing
extends Sprite2D

# 一圈一直跳動的電：同一張圖換著角度和正反面播放

const FRAME_TIME := 0.08

var time := 0.0
var quarter_turns := 0

func _process(delta: float) -> void:
	time -= delta
	if time <= 0.0:
		time = FRAME_TIME
		quarter_turns = (quarter_turns + randi_range(1, 3)) % 4
		rotation = quarter_turns * PI / 2
		flip_h = not flip_h
