class_name Metabolism
extends Spell

# 每秒補 1 點生命。每次施放各自計算，所以可以疊加

const HEAL_PER_SECOND := 1.0

var ticks_left := 2

func _on_heal_timer_timeout() -> void:
	if not multiplayer.is_server():
		return
	source.health_component.heal.rpc(HEAL_PER_SECOND)
	ticks_left -= 1
	if ticks_left == 0 or source.health_component.is_dead:
		request_remove()
