class_name StoneSpike
extends Node2D

const RISE_TIME := 0.12
const STAY_TIME := 0.55
const SINK_TIME := 0.2

var spell: Spell

func _ready() -> void:
	# 不從地底往上移，直接從地面長出來，才不會蓋到地面的圖
	$Sprite.scale.y = 0.0
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property($Sprite, "scale:y", 1.0, RISE_TIME)
	tween.tween_interval(STAY_TIME)
	tween.tween_property($Sprite, "scale:y", 0.0, SINK_TIME)
	$HitTimer.start(RISE_TIME + 0.1)

# 升起的瞬間才有傷害，之後走過去不會受傷
func _on_hitbox_area_entered(area: Area2D) -> void:
	var hurtbox := area.get_parent() as HurtboxComponent
	if hurtbox == null or not multiplayer.is_server() or $HitTimer.is_stopped():
		return
	if hurtbox.get_multiplayer_authority() != spell.caster_pid:
		spell.hit(hurtbox)
