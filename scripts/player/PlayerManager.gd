extends Node
var players := {}

func register_player(pid: int, player: Node):
	players[pid] = player

func get_player(pid: int) -> Node:
	var player = players.get(pid)
	return player if is_instance_valid(player) else null

func get_opponent(pid: int) -> Player:
	for other_pid in players:
		if other_pid != pid and is_instance_valid(players[other_pid]):
			return players[other_pid]
	return null

func get_living_players() -> Array[Player]:
	var living: Array[Player] = []
	for player in players.values():
		if is_instance_valid(player) and not player.is_queued_for_deletion() and not player.health_component.is_dead:
			living.append(player)
	return living

@rpc("any_peer", "call_local")
func announce_player(pid: int, path: NodePath):
	var player = get_node_or_null(path)
	if player:
		register_player(pid, player)
