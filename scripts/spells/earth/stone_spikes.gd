class_name StoneSpikes
extends Spell

# 沿著地面依序升起五根石錐，被直接頂到的對手受傷並滯空

const SPIKE := preload("res://scenes/spells/earth/stone_spike.tscn")

const COUNT := 5
const FIRST_DISTANCE := 85.0
const SPACING := 76.0
const INTERVAL := 0.25
const MAX_STEP := 80.0 # 地面高低差超過這個高度就停下來
const AIRBORNE_TIME := 1.0

var next_ground := Vector2.ZERO # 上一根的位置，下一根從這裡往前找
var spikes_raised := 0

func _init() -> void:
	damage = 1

func cast() -> bool:
	next_ground = find_ground_below(global_position)
	global_position = next_ground
	$SpikeTimer.start(INTERVAL)
	_raise_next()
	return true

# 每一端用同樣的地形各自升起石錐，命中由 host 判斷
func _raise_next() -> void:
	var distance := FIRST_DISTANCE if spikes_raised == 0 else SPACING
	var ahead := next_ground + Vector2(facing * distance, -MAX_STEP)
	var ground := find_ground_below(ahead)
	if spikes_raised == COUNT or ground == Vector2.ZERO or absf(ground.y - next_ground.y) > MAX_STEP:
		$SpikeTimer.stop()
		$EndTimer.start()
		return
	next_ground = ground
	spikes_raised += 1
	var spike: StoneSpike = SPIKE.instantiate()
	spike.spell = self
	spike.position = to_local(ground)
	add_child(spike)

func hit(hurtbox: HurtboxComponent) -> void:
	deal_damage(hurtbox)
	add_effect(hurtbox, "airborne", AIRBORNE_TIME, 1.0, "airborne")

func _on_spike_timer_timeout() -> void:
	_raise_next()

func _on_end_timer_timeout() -> void:
	request_remove()
