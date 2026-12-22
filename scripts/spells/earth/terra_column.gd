class_name TerraColumn
extends Spell

@export var lift_time := 1.0 # 滯空幾秒
@onready var anim := $AnimationPlayer

var hitbox_enabled := false

func _ready():
	damage = 2
	anim.play("raise")
	await anim.animation_finished

func hit(hurtbox):
	deal_damage(hurtbox)
	add_effect(hurtbox, "airborne", lift_time, 1.0, "airborne")
