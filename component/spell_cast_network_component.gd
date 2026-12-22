extends Component
class_name SpellCastNetworkComponent

@export var player: Node
@export var spell_factory: SpellFactoryComponent
@export var mana_component: ManaComponent


@rpc("any_peer")
func server_cast(spell_name: String, target_pos: Vector2, caster_pid: int, facing: float):
	if !multiplayer.is_server():
		return
	
	var spell_info = SpellRegistry.get_spell_info(spell_name)
	if spell_info.is_empty():
		return
	
	# 0 代表 host 自己呼叫
	var sender := multiplayer.get_remote_sender_id()
	if sender != 0 and (sender != caster_pid or sender != get_multiplayer_authority()):
		return
	
	var spell_id = SpellManager.get_new_id()
	rpc("spawn_spell", spell_name, target_pos, caster_pid, spell_id, facing)


@rpc("any_peer", "call_local")
func spawn_spell(spell_name: String, target_pos: Vector2, caster_pid: int, spell_id: int, facing: float):
	var spell = spell_factory.spawn_spell(spell_name, target_pos, caster_pid, spell_id, facing)

	spell.cast()
  
	if caster_pid == multiplayer.get_unique_id():
		AchievementManager.record_cast(spell_name)
	else:
		var battle_ui := get_tree().get_root().get_node_or_null("Game/UI/Battle_UI")
		if battle_ui:
			battle_ui.reveal_enemy_spell(spell_name)
