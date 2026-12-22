class_name Firebomb
extends Spell

# 投向滑鼠指的地方，碰到地面之後燒出一片火場，裡面的人（包含自己）每秒受到傷害

const FLAME := preload("res://scenes/spells/fire/flame.tscn")

const MAX_RANGE := 700.0
const MIN_FLIGHT_TIME := 0.35
const MAX_FLIGHT_TIME := 0.85
const GRAVITY := 1100.0
const SPIN_SPEED := 8.0
const BURN_TIME := 5.0
const HIT_INTERVAL := 1.0
const FLAME_COUNT := 7
const FLAME_SPACING := 40.0
const MAX_STEP := 40.0 # 地面高低差超過這個高度的地方燒不過去
const LOWEST_Y := 400.0

@onready var bomb: Sprite2D = $Bomb
@onready var burn_area: Area2D = $BurnArea

var velocity := Vector2.ZERO
var is_burning := false
var burn_time := 0.0
var next_hit: Dictionary = {} # 受擊框 -> 下一次可以燒它的時間

func _init() -> void:
	damage = 1
	is_projectile = true

# 拋物線剛好會經過滑鼠指的地方，太遠的話就丟到最遠距離
func cast() -> bool:
	rotation = 0.0
	var offset := (target_pos - global_position).limit_length(MAX_RANGE)
	var flight_time := lerpf(MIN_FLIGHT_TIME, MAX_FLIGHT_TIME, offset.length() / MAX_RANGE)
	velocity = offset / flight_time + Vector2.UP * GRAVITY * flight_time / 2
	return true

func _physics_process(delta: float) -> void:
	if is_burning:
		_burn(delta)
		return
	velocity.y += GRAVITY * delta
	position += velocity * delta
	bomb.rotation += SPIN_SPEED * signf(velocity.x) * delta
	if global_position.y > LOWEST_Y:
		request_remove()

# 碰到地形或岩石
func hit_body(_body: Node2D) -> void:
	if is_burning:
		return
	# 炸彈已經稍微陷進去了，從上面一點的地方往下找落點
	var landing := find_ground(get_world_2d(), global_position + Vector2.UP * 40, OBSTACLE_LAYERS)
	if landing == Vector2.ZERO:
		request_remove()
	else:
		land.rpc(landing)

@rpc("any_peer", "call_local")
func land(landing: Vector2) -> void:
	is_burning = true
	is_projectile = false
	global_position = landing
	bomb.visible = false
	$HitboxComponent/Hitbox/CollisionShape2D.set_deferred("disabled", true)

	# 從落點往兩邊延燒，遇到落差就停
	var left := 0.0
	var right := 0.0
	_add_flame(Vector2.ZERO)
	for side in [-1.0, 1.0]:
		var previous := landing
		for i in FLAME_COUNT / 2:
			var offset: float = side * (i + 1) * FLAME_SPACING
			var ground := find_ground(get_world_2d(), Vector2(landing.x + offset, previous.y - MAX_STEP), OBSTACLE_LAYERS)
			if ground == Vector2.ZERO or absf(ground.y - previous.y) > MAX_STEP:
				break
			_add_flame(to_local(ground))
			previous = ground
			left = minf(left, offset)
			right = maxf(right, offset)
	var shape: RectangleShape2D = $BurnArea/CollisionShape2D.shape
	shape.size.x = right - left + FLAME_SPACING
	$BurnArea.position.x = (left + right) / 2
	$BurnArea/CollisionShape2D.set_deferred("disabled", false)

func _add_flame(offset: Vector2) -> void:
	var flame: Node2D = FLAME.instantiate()
	flame.position = offset
	add_child(flame)

# 走進火場的當下就會燒到，之後每秒一次
func _burn(delta: float) -> void:
	if not multiplayer.is_server():
		return
	burn_time += delta
	if burn_time >= BURN_TIME:
		request_remove()
		return
	for hurtbox in get_targets(burn_area, true):
		if burn_time >= next_hit.get(hurtbox, 0.0):
			next_hit[hurtbox] = burn_time + HIT_INTERVAL
			deal_damage(hurtbox)
