class_name TerraColumnSpell
extends Spell


var spell_factory: SpellFactoryComponent = null
var ground_pos: Vector2

func cast() -> bool:
	if !multiplayer.is_server():
		return false
	
	ground_pos = find_ground_below(global_position)
	if ground_pos == Vector2.ZERO:
		request_remove()
		return false
	
	_fire()
	
	request_remove()
	return true


@rpc("any_peer", "call_local")
func spawn_column(pos: Vector2, spell_id: int, caster_pid: int):
	if spell_factory == null:
		var player = PlayerManager.get_player(caster_pid)
		if player:
			spell_factory = player.get_node("SpellFactoryComponent")
		else:
			printerr("Can't find player whose caster_pid is ", caster_pid)
			return

	spell_factory.spawn_spell("terra_column", pos, caster_pid, spell_id)


func _fire():
	if spell_factory == null:
		var player = PlayerManager.get_player(caster_pid)
		if player:
			spell_factory = player.get_node("SpellFactoryComponent")
		else:
			printerr("Can't find player whose caster_pid is ", caster_pid)
			return
	
	SpellManager.clear_spell_by_name("TerraColumn-", caster_pid)

	var new_spell_id = SpellManager.get_new_id()
	rpc("spawn_column", ground_pos, new_spell_id, caster_pid)
	
