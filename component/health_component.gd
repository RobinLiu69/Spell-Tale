class_name HealthComponent
extends Component

@export var health_bar: HealthBar

signal health_changed(new_health: float)
signal shield_changed(new_shield: float)

const MAX_HEALTH := 10.0

var health: float = MAX_HEALTH
var is_dead: bool = false
var has_lost_health := false # 這一回合扣過血，後來補回來也算

# 來源 -> 剩餘的護盾。分開記，才知道某個來源的護盾是不是已經被打破
var shields: Dictionary = {}

func _ready() -> void:
	health_bar.init_health(health)

func damage(attack: Attack):
	if is_dead:
		return
	_change_health(-_absorb(attack.damage))
	print(health)
	
	if health <= 0 and not is_dead:
		is_dead = true
		owner.die()

func _change_health(amount: float) -> void:
	# 去掉浮點誤差，否則剩 0.0000001 也算活著
	health = minf(snappedf(health + amount, 0.01), MAX_HEALTH)
	if amount < 0.0:
		has_lost_health = true
	health_bar.health = health
	emit_signal("health_changed", health)

# 由 host 呼叫，不會超過上限，也救不回已經倒下的人
@rpc("any_peer", "call_local")
func heal(amount: float) -> void:
	if not is_dead:
		_change_health(amount)

# 用生命值付法術的代價，在每一端呼叫。不算受到攻擊，所以護盾擋不了；要先確認付完還活著
func pay(amount: float) -> void:
	_change_health(-amount)

# 護盾先擋，先獲得的先用掉。回傳擋不住、要從生命值扣的部分
func _absorb(amount: float) -> float:
	if shields.is_empty():
		return amount
	for source in shields.keys():
		var absorbed := minf(shields[source], amount)
		amount -= absorbed
		_set_shield(source, shields[source] - absorbed)
	shield_changed.emit(get_shield())
	return amount

func _set_shield(source: String, amount: float) -> void:
	amount = snappedf(amount, 0.01)
	if amount > 0.0:
		shields[source] = amount
	else:
		shields.erase(source)

# 由 host 呼叫；同一個來源的護盾最多累積到 limit
@rpc("any_peer", "call_local")
func add_shield(source: String, amount: float, limit: float) -> void:
	if is_dead:
		return
	_set_shield(source, minf(shields.get(source, 0.0) + amount, limit))
	shield_changed.emit(get_shield())

func get_shield() -> float:
	var total := 0.0
	for source in shields:
		total += shields[source]
	return total

func reset():
	shields.clear()
	shield_changed.emit(0.0)
	is_dead = false
	has_lost_health = false
	health = MAX_HEALTH
	health_bar.health = health
	emit_signal("health_changed", health)
