extends Node2D

# 漲潮的水面。只畫在比水面低的地面上，高地不會被蓋住

const BODY := Color("4d6df3", 0.5)
const DEEP := Color("2f49b8", 0.35)
const CREST := Color("c9dcff", 0.9)
const CREST_HEIGHT := 4.0
const WAVE_HEIGHT := 3.0
const WAVE_LENGTH := 0.045
const WAVE_SPEED := 2.2

var ground: PackedFloat32Array = [] # 每一格地面的高度
var left := 0.0
var step := 8.0
var water_y := 0.0
var time := 0.0

func setup(new_ground: PackedFloat32Array, new_left: float, new_step: float) -> void:
	ground = new_ground
	left = new_left
	step = new_step

func show_water(new_water_y: float) -> void:
	water_y = new_water_y

func _process(delta: float) -> void:
	time += delta
	queue_redraw()

func _draw() -> void:
	for i in ground.size():
		var depth := ground[i] - water_y
		if depth <= 0.0:
			continue
		var x := left + i * step
		# 高度取整數，看起來才是一格一格的像素浪
		var wave := roundf(sin(x * WAVE_LENGTH + time * WAVE_SPEED) * minf(WAVE_HEIGHT, depth / 2))
		var top := water_y + wave
		draw_rect(Rect2(x, top, step, ground[i] - top), BODY)
		draw_rect(Rect2(x, top + (ground[i] - top) / 2, step, (ground[i] - top) / 2), DEEP)
		draw_rect(Rect2(x, top, step, minf(CREST_HEIGHT, depth)), CREST)
