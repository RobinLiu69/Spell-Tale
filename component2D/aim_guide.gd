class_name AimGuide
extends Component2D

# 只有自己看得到的施法輔助：
# 1. 可以選朝向的法術：按住按鍵時顯示要放在哪裡、朝哪一邊，移動滑鼠選左右，放開才放出去
# 2. 需要鎖定對象的法術：可以施放的時候，標出會鎖定誰
@export var entity: CharacterBody2D

const TURN_DISTANCE := 12.0 # 滑鼠移動超過這個距離才算選了左右
const GHOST_SIZE := 64.0
const COLOR := Color("f7c648")

var spell_name := "" # 正在選朝向的法術，空字串代表沒有
var action := ""
var origin := Vector2.ZERO # 按下按鍵時滑鼠的位置，也就是放置的位置
var facing := 1.0

func _ready() -> void:
	top_level = true
	z_index = 10

func start(new_spell_name: String, new_action: String, new_origin: Vector2) -> void:
	spell_name = new_spell_name
	action = new_action
	origin = new_origin
	facing = -1.0 if origin.x < entity.global_position.x else 1.0

func _process(_delta: float) -> void:
	if not entity.is_multiplayer_authority():
		return
	queue_redraw()
	if spell_name == "":
		return
	var offset: float = get_global_mouse_position().x - origin.x
	if absf(offset) > TURN_DISTANCE:
		facing = signf(offset)
	if not entity.can_cast():
		spell_name = ""
	elif not Input.is_action_pressed(action):
		var released := spell_name
		spell_name = ""
		entity.request_cast(released, origin, facing)

func _draw() -> void:
	if spell_name != "":
		_draw_placement()
	elif entity.is_multiplayer_authority() and entity.can_cast():
		_draw_lock()

func _draw_placement() -> void:
	var ground := Spell.find_ground(get_world_2d(), origin)
	if ground == Vector2.ZERO:
		return
	var center := ground + Vector2.UP * GHOST_SIZE / 2
	var rect := Rect2(center - Vector2.ONE * GHOST_SIZE / 2, Vector2.ONE * GHOST_SIZE)
	draw_texture_rect(SpellRegistry.get_spell_icon(spell_name), rect, false, Color(1, 1, 1, 0.6))
	for i in 3:
		var tip := center + Vector2(facing * (64 + i * 26), 0)
		draw_colored_polygon([tip, tip + Vector2(-facing * 14, -12), tip + Vector2(-facing * 14, 12)], Color(COLOR, 1.0 - i * 0.3))

# 用四個角框住會被鎖定的人
func _draw_lock() -> void:
	var mouse := get_global_mouse_position()
	var can_lock := false
	for spell in [entity.spell_1, entity.spell_2, entity.spell_3]:
		if SpellRegistry.get_spell_info(spell).get("requires", "") == "target":
			can_lock = entity.spell_con_component.get_denied_reason(spell, mouse) == ""
	if not can_lock:
		return
	var target := Ignite.find_target(entity, mouse)
	var center := target.global_position + Vector2(0, 8)
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var point: Vector2 = center + corner * Vector2(52, 72)
		draw_rect(Rect2(point, Vector2(-corner.x * 20, -corner.y * 4)).abs(), COLOR)
		draw_rect(Rect2(point, Vector2(-corner.x * 4, -corner.y * 20)).abs(), COLOR)
