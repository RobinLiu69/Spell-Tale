extends Component
class_name SpellFactoryComponent

@export var player: Node
var last_spawned_spell: Spell = null

func spawn_spell(spell_name: String, target_pos: Vector2, caster_pid: int, spell_id: int, facing := 1.0) -> Spell:
	var spell_info := SpellRegistry.get_spell_info(spell_name)
	if !spell_info:
		printerr("No ", spell_name, " info")
		return
	var cast_at: String = spell_info.get("cast_at")
	var packed_scene: PackedScene = spell_info.get("packed_scene")
	var spell: Spell = packed_scene.instantiate()

	spell.set_multiplayer_authority(caster_pid)
	spell.name += "-"+str(spell_id)
	spell.caster_pid = caster_pid
	spell.spell_id = spell_id
	spell.source = player
	spell.element = SpellRegistry.get_spell_element(spell_name)
	spell.target_pos = target_pos
	spell.facing = facing
	
	# 方向以施放當下滑鼠的位置為準，不看各端自己同步到的瞄準方向，兩邊看到的彈道才會一樣
	match cast_at:
		"marker":
			var hand: Node2D = player.get_node("SpellConComponent")
			spell.rotation = hand.global_position.angle_to_point(target_pos)
			spell.position = hand.global_position + hand.marker_2d.position.rotated(spell.rotation)
			player.get_tree().current_scene.add_child(spell)
		"player_pos":
			player.add_child(spell)
		"marker_dir+player_pos":
			spell.rotation = player.get_node("SpellConComponent").global_position.angle_to_point(target_pos)
			player.add_child(spell)
		"target_pos":
			spell.position = target_pos
			player.get_tree().current_scene.add_child(spell)
		_:
			spell.position = player.global_position
			player.get_tree().current_scene.add_child(spell)
	
	
	SpellManager.register_spell(spell_id, spell)
	SpellManager.register_spell_on_clients(spell_id, spell)
	
	
	last_spawned_spell = spell
	return spell
