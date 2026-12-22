class_name VoidSnare
extends Spell

@onready var anim: AnimationPlayer = $AnimationPlayer

func _init() -> void:
	damage = 3

func _ready():
	if anim:
		anim.play("fire")


@rpc("call_local")
func remove_self():
	queue_free()

func hit(hurtbox: HurtboxComponent) -> void:
	deal_damage(hurtbox)

func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	request_remove()
