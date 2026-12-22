class_name ControlSetting
extends VBoxContainer

const ACTION_NAMES := {
	"left": "Move left",
	"right": "Move right",
	"jump": "Jump",
	"special_1": "Spell 1",
	"special_2": "Spell 2",
	"special_3": "Spell 3",
	"pause": "Menu",
}

var buttons: Dictionary = {}
var waiting_for_action := ""

func _ready() -> void:
	%Footer.get_node("ResetAction").action = Callable(self, "_on_reset_pressed")
	for action in Global.BINDABLE_ACTIONS:
		_add_row(action)
	update_buttons()

func _add_row(action: String) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = ACTION_NAMES[action]
	label.theme_type_variation = &"Strong"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var button := Button.new()
	button.custom_minimum_size.x = 320
	button.pressed.connect(_on_key_button_pressed.bind(action))
	row.add_child(label)
	row.add_child(button)
	%Rows.add_child(row)
	buttons[action] = button

func is_waiting_for_key() -> bool:
	return waiting_for_action != ""

func _on_key_button_pressed(action: String) -> void:
	AudioManager.play_click_sound()
	update_buttons()
	waiting_for_action = action
	buttons[action].text = "Press a key..."

func _input(event: InputEvent) -> void:
	if not is_waiting_for_key() or not event is InputEventKey or not event.pressed:
		return
	get_viewport().set_input_as_handled()
	_bind_key(waiting_for_action, OS.get_keycode_string(event.keycode))
	waiting_for_action = ""
	update_buttons()

func _bind_key(action: String, key: String) -> void:
	for other_action in Global.keybindings:
		if other_action != action and Global.keybindings[other_action] == key:
			%MessageLabel.text = "%s is already used for %s." % [key, ACTION_NAMES[other_action]]
			return
	Global.keybindings[action] = key
	Global.apply_keybindings()
	%MessageLabel.text = "%s is now %s." % [ACTION_NAMES[action], key]

func _on_reset_pressed() -> void:
	waiting_for_action = ""
	Global.keybindings = Global.DEFAULT_KEYBINDINGS.duplicate()
	Global.apply_keybindings()
	%MessageLabel.text = "All keys are back to their defaults."
	update_buttons()

func update_buttons() -> void:
	for action in buttons:
		buttons[action].text = Global.keybindings.get(action, "-")
