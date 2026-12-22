extends Component
class_name ManaComponent

var max_mana: Dictionary = {
	"fire": 10,
	"water": 10,
	"earth": 10,
	"grass": 10,
	"electric": 10,
	"light": 10,
	"dark": 10,
}
@export var current_mana: Dictionary = {
	"fire": 0,
	"water": 0,
	"earth": 0,
	"grass": 0,
	"electric": 0,
	"light": 0,
	"dark": 0,
}

@export var main_interval: float = 2.0 # 主元素每幾秒回 1 點
@export var side_interval: float = 4.0 # 其他用得到的元素每幾秒回 1 點
@export var regen_enabled: bool = true

var gain_log: Array[String] = []
@export var gain_log_max_len: int = 20

var regen_elements: Array[String] = [] # 第一個是主元素
var _regen_timers: Dictionary = {}

signal mana_changed(current_mana)

# 主元素之外，選的法術會用到的元素也要能回魔，否則那些法術永遠放不出來
func _ready():
	var elements: Array[String] = [Global.selected_element]
	for spell_name in [Global.spell_1, Global.spell_2, Global.spell_3]:
		elements.append_array(SpellRegistry.get_spell_info(spell_name).get("mana_cost", {}).keys())
	add_regen_elements(elements)

func _process(delta: float) -> void:
	# 只由擁有者回魔，再同步給其他端
	if !is_multiplayer_authority():
		return
	var player := get_parent() as Player
	if player and player.confusion_count > 0:
		return
	update_component(delta)

func update_component(delta: float) -> void:
	if not regen_enabled:
		return

	for element in regen_elements:
		if current_mana[element] >= max_mana[element]:
			_regen_timers[element] = 0.0
			continue

		_regen_timers[element] += delta

		if _regen_timers[element] >= get_regen_interval(element):
			_regen_timers[element] = 0.0
			gain_mana(element, 1)

func get_regen_interval(element: String) -> float:
	return main_interval if element == regen_elements[0] else side_interval

# 距離下一點魔力的進度，0 ~ 1
func get_regen_progress(element: String) -> float:
	if not element in regen_elements:
		return 0.0
	return clampf(_regen_timers[element] / get_regen_interval(element), 0.0, 1.0)

func gain_mana(element: String, amount: int) -> void:
	if not current_mana.has(element) or not max_mana.has(element):
		return

	var old_value = current_mana[element]
	current_mana[element] = clamp(current_mana[element] + amount, 0, max_mana[element])
	
	if current_mana[element] > old_value:
		for i in amount:
			_add_to_gain_log(element)
		rpc("sync_mana", current_mana)

func has_enough_multi(cost_dict: Dictionary) -> bool:
	for element in cost_dict.keys():
		if current_mana.get(element, 0) < cost_dict[element]:
			return false
	return true

func use_mana_multi(cost_dict: Dictionary) -> bool:
	if not has_enough_multi(cost_dict):
		return false
	for element in cost_dict.keys():
		current_mana[element] -= cost_dict[element]
		
	rpc("sync_mana", current_mana)
	
	return true
	
@rpc("authority", "call_local")
func sync_mana(current: Dictionary):
	current_mana = current
	emit_signal("mana_changed", current_mana)

func add_regen_elements(elements: Array[String]) -> void:
	for element in elements:
		if current_mana.has(element) and not element in regen_elements:
			regen_elements.append(element)
			_regen_timers[element] = 0.0

func set_mana_limit(element: String, max_value: int, current_value: int = -1) -> void:
	max_mana[element] = max_value
	current_mana[element] = current_value if current_value >= 0 else max_value

func _add_to_gain_log(element: String) -> void:
	gain_log.append(element)
	if gain_log.size() > gain_log_max_len:
		gain_log.pop_front()

# 補滿所有用得到的元素
func refill() -> void:
	for element in regen_elements:
		current_mana[element] = max_mana[element]
	rpc("sync_mana", current_mana)

# 每回合從 0 開始累積，由擁有者歸零再同步
func reset():
	for element in regen_elements:
		_regen_timers[element] = 0.0
	if is_multiplayer_authority():
		for element in current_mana:
			current_mana[element] = 0
		rpc("sync_mana", current_mana)
