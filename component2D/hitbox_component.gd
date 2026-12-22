extends Component2D

@export var spell: Spell
@export var hitbox: Area2D

func _ready() -> void:
	hitbox.area_entered.connect(_on_area_2d_area_entered)
	hitbox.body_entered.connect(_on_area_2d_body_entered)

func _on_area_2d_body_entered(body: Node2D) -> void:
	if !multiplayer.is_server() or spell.is_remove_requested or body is Player:
		return
		
	spell.hit_body(body)


func _on_area_2d_area_entered(area: Area2D) -> void:
	if !multiplayer.is_server() or spell.is_remove_requested:
		return

	if area is WaterCurtain:
		area.block(spell)
		return

	var hurtbox = area.get_parent()

	if hurtbox is HurtboxComponent:
		if hurtbox.get_multiplayer_authority() != spell.get_multiplayer_authority():
			spell.hit(hurtbox)
