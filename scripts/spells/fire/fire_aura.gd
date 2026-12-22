class_name FireAura
extends Spell

@onready var timer := $DamageTimer
@onready var anim := $AnimationPlayer
@onready var hitbox: Area2D = $HitboxComponent/Hitbox

var damage_per_second := 1.0
var ticks_per_second := 2
var duration := 5.0
var ticks_left := int(duration * ticks_per_second)


func _ready() -> void:
	damage = damage_per_second / ticks_per_second
	timer.start(1.0 / ticks_per_second)
	anim.play("fire_aura_playing")


# 範圍內的所有人都會被燒到，包含自己
func _on_damage_timer_timeout() -> void:
	if not multiplayer.is_server():
		return
	# 先燒對手，兩邊同時倒下時才不會算自己先倒
	var targets := get_targets(hitbox, true)
	targets.sort_custom(func(a, _b): return a.get_multiplayer_authority() != caster_pid)
	for hurtbox in targets:
		deal_damage(hurtbox)

	ticks_left -= 1
	if ticks_left == 0:
		request_remove()


func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	anim.play("fire_aura_playing")
