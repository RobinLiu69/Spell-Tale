class_name Totem
extends Spell

# 立在地上的法術：有生命值，可以被對手打掉。每位玩家同一種圖騰只能有一座

const PIP_SIZE := 8.0
const PIP_GAP := 4.0

var totem_type: String = "Untyped Totem"
var max_health := 1.0
var health := 1.0
var height := 64.0

func cast() -> bool:
	var ground := find_ground_below(global_position)
	if ground == Vector2.ZERO:
		request_remove()
		return false
	global_position = ground + Vector2.UP * height / 2
	if multiplayer.is_server():
		_remove_previous_totem()
	return true

func _remove_previous_totem() -> void:
	for spell in SpellManager.spell_dict.values():
		if is_instance_valid(spell) and spell != self and spell.get_script() == get_script() and spell.caster_pid == caster_pid:
			spell.request_remove()

func is_enemy() -> bool:
	return caster_pid != multiplayer.get_unique_id()

# 由 HurtboxComponent 在每一端呼叫
func got_hit(attack: Attack) -> void:
	health -= attack.damage
	queue_redraw()
	modulate = Color(2.0, 2.0, 2.0)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.2)
	if health <= 0:
		request_remove()

# 頭上用小方塊表示剩餘生命
func _draw() -> void:
	var count := ceili(max_health)
	var width := count * (PIP_SIZE + PIP_GAP) - PIP_GAP
	var color := Color("e3553f") if is_enemy() else Color("f7c648")
	for i in count:
		var rect := Rect2(-width / 2 + i * (PIP_SIZE + PIP_GAP), -height / 2 - 20, PIP_SIZE, PIP_SIZE)
		draw_rect(rect.grow(2), Color("0b0d1a"))
		if i < ceili(health):
			draw_rect(rect, color)
