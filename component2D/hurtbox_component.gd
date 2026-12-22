class_name HurtboxComponent
extends Component2D

@export var entity: Node2D # 要有 got_hit(attack)
@export var hurtbox: Area2D

@rpc("any_peer", "call_local")
func damage(_attack: Dictionary):
	var attack: Attack = Attack.deserialize(_attack)
	#print(Attack.deserialize(attack).damage)

	if entity:
		entity.got_hit(attack)
