extends Node
var players := {}

func register_player(pid: int, player: Node):
	players[pid] = player

func get_player(pid: int) -> Node:
	var player = players.get(pid)
	return player if is_instance_valid(player) else null

@rpc("any_peer", "call_local")
func announce_player(pid: int, path: NodePath):
	var player = get_node_or_null(path)
	if player:
		register_player(pid, player)
