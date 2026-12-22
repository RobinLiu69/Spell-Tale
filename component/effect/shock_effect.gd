class_name ShockEffect
extends Effect

# 感電：每秒麻痺一下。level 是層數，每多一層就多麻痺 0.1 秒

const MAX_STACKS := 5.0
const PARALYZE_TIME := 0.1
const INTERVAL := 1.0

var time := 0.0
var sparks := ShockSparks.new()

func apply():
	sparks.count = int(level) + 1
	component.entity.add_child(sparks)

func refresh(new_id: int, new_duration: float):
	super(new_id, new_duration)
	time = 0.0

func update(delta):
	if is_removed:
		return
	var is_paralyzed := fmod(time, INTERVAL) < PARALYZE_TIME * level
	time += delta
	if is_paralyzed != (behavior_name != ""):
		behavior_name = "ParalyzedBehavior" if is_paralyzed else ""
		refresh_behavior()

func remove():
	sparks.queue_free()
	refresh_behavior()

func get_status_name() -> String:
	return "%s x%d" % [super(), level]
