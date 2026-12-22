class_name RisingTide
extends Spell

# 在地圖最低的地面淹一層水，走在水裡的人都會被緩速，包含自己。
# 再放一次會多疊一層；不管是誰放的，場上只會有一片水，持續到回合結束

const MAX_LAYERS := 3
const LAYER_HEIGHT := 16.0
const SLOW_PER_LAYER := 0.1
const SLOW_INTERVAL := 0.25
const SLOW_TIME := 0.6
const RISE_TIME := 0.8

const STEP := 8.0 # 地形每一格的寬度
const EDGE := 1640.0 # 地圖左右兩端
const FEET := 65.0 # 角色中心到腳底的距離

@onready var surface: Node2D = $Surface

var layers := 0
var floor_y := 0.0 # 最低的地面
var water_y := 0.0 # 目前的水面

static func find_active() -> RisingTide:
	for spell in SpellManager.spell_dict.values():
		if is_instance_valid(spell) and spell is RisingTide and spell.layers > 0:
			return spell
	return null

static func get_active_layers() -> int:
	var tide := find_active()
	return tide.layers if tide else 0

func cast() -> bool:
	if not multiplayer.is_server():
		return true
	var active := find_active()
	if active:
		request_remove()
		if active.layers < MAX_LAYERS:
			active.set_layers.rpc(active.layers + 1)
	else:
		set_layers.rpc(1)
	return true

@rpc("any_peer", "call_local")
func set_layers(count: int) -> void:
	if layers == 0:
		_measure_ground()
		$SlowTimer.start(SLOW_INTERVAL)
	layers = count
	var level := floor_y - layers * LAYER_HEIGHT
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(_set_water_y, water_y, level, RISE_TIME)

func _set_water_y(value: float) -> void:
	water_y = value
	surface.show_water(water_y)

func _measure_ground() -> void:
	global_position = Vector2.ZERO
	var heights: PackedFloat32Array = []
	var x := -EDGE + STEP / 2
	while x < EDGE:
		heights.append(find_ground_below(Vector2(x, -900)).y)
		x += STEP
	floor_y = Array(heights).max()
	water_y = floor_y
	surface.setup(heights, -EDGE, STEP)

# 腳在水面下才算走在水裡，站在高地或岩石上就不受影響
func _on_slow_timer_timeout() -> void:
	if not multiplayer.is_server():
		return
	for player in PlayerManager.get_living_players():
		if player.global_position.y + FEET > water_y + 2.0:
			add_player_effect(player, "water_slow", SLOW_TIME, 1.0 - layers * SLOW_PER_LAYER, "rising_tide")
