class_name VoidSnare
extends Spell

const ROOT_TIME := 1.0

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
	add_effect(hurtbox, "root", ROOT_TIME)

func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	request_remove()
