class_name Totem
extends Spell

# 有生命值、可以被對手打掉的法術。每位玩家同一種只能有一個，再放一次舊的就會消失

const PIP_SIZE := 8.0
const PIP_GAP := 4.0

var max_health := 1.0
var health := 1.0
var height := 64.0 # 圖的高度，生命值畫在它的上面

func cast() -> bool:
	if not _place():
		request_remove()
		return false
	if multiplayer.is_server():
		remove_previous()
	return true

# 決定要立在哪裡，回傳 false 代表這裡放不了
func _place() -> bool:
	var ground := find_ground_below(global_position)
	if ground == Vector2.ZERO:
		return false
	global_position = ground + Vector2.UP * height / 2
	return true

func is_enemy() -> bool:
	return caster_pid != multiplayer.get_unique_id()

# 對手的圖騰和對手一樣描紅邊
func outline_if_enemy(sprite: Sprite2D) -> void:
	if is_enemy():
		sprite.material = ShaderMaterial.new()
		sprite.material.shader = Player.OUTLINE_SHADER

# 由 HurtboxComponent 在每一端呼叫
func got_hit(attack: Attack) -> void:
	lose_health(attack.damage)

@rpc("any_peer", "call_local")
func lose_health(amount: float) -> void:
	health = snappedf(health - amount, 0.01)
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
