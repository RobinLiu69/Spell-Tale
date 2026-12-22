extends CanvasLayer

# 畫面上方的短訊息，換場景時也會留著
const SHOW_TIME := 3.5
const SLIDE_TIME := 0.25

@onready var panel: PanelContainer = $Panel

var queue: Array[Dictionary] = []
var is_showing := false

func _ready() -> void:
	panel.visible = false

func show_message(text: String, icon: Texture2D = null) -> void:
	queue.append({"text": text, "icon": icon})
	if not is_showing:
		_show_next()

func _show_next() -> void:
	is_showing = not queue.is_empty()
	panel.visible = is_showing
	if not is_showing:
		return
	var message: Dictionary = queue.pop_front()
	%Text.text = message["text"]
	%Icon.texture = message["icon"]
	%Icon.visible = message["icon"] != null
	panel.reset_size()
	panel.position.x = (get_viewport().get_visible_rect().size.x - panel.size.x) / 2

	var top := panel.offset_top
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "position:y", top, SLIDE_TIME).from(-panel.size.y)
	tween.tween_interval(SHOW_TIME)
	tween.tween_property(panel, "position:y", -panel.size.y, SLIDE_TIME)
	tween.tween_callback(func() -> void:
		panel.position.y = top
		_show_next()
	)
