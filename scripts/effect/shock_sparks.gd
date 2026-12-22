class_name ShockSparks
extends Node2D

# 感電的人身上劈啪作響的電光，層數越多越多道

const PIECES := preload("res://resources/images/spells/electric/thunderbolt_4.png")
const REGIONS: Array[Rect2] = [Rect2(94, 139, 30, 40), Rect2(110, 304, 36, 41), Rect2(111, 397, 18, 29), Rect2(130, 437, 33, 32), Rect2(98, 726, 29, 34)]
const AREA := Rect2(-38, -48, 76, 108)
const FRAME_TIME := 0.09

var count := 2
var time := 0.0

func _process(delta: float) -> void:
	time -= delta
	if time <= 0.0:
		time = FRAME_TIME
		queue_redraw()

func _draw() -> void:
	for i in count:
		var region: Rect2 = REGIONS.pick_random()
		var center := AREA.position + AREA.size * Vector2(randf(), randf())
		draw_set_transform(center, randi() % 4 * PI / 2)
		draw_texture_rect_region(PIECES, Rect2(-region.size / 2, region.size), region)
