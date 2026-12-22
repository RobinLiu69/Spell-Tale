extends Control

const SPELL_CARD := preload("res://scenes/ui/components/spell_card.tscn")
const ELEMENT_BUTTON := preload("res://scenes/ui/components/element_button.tscn")

@onready var fight_button: Button = %FightButton
@onready var notify_label: Label = %NotifyLabel
@onready var slots: Array[SpellSlot] = [%QSlot, %WSlot, %ESlot]

var selected_spell_ids: Array[String] = ["", "", ""] # 依序對應三個技能鍵，空字串代表還沒選
var selected_element := ""
var cards: Dictionary = {} # spell_id -> SpellCard
var element_buttons: Dictionary = {}
var detail_spell_id := ""
var character_list: Array = []
var current_character_index := 0

func _ready() -> void:
	$BackButtonAction.action = Callable(self, "_on_back_button_pressed")
	$Content/FightAction.action = Callable(self, "_on_fight_pressed")
	$Content/Character/Box/Selector/LeftButtonAction.action = Callable(self, "_on_left_pressed")
	$Content/Character/Box/Selector/RightButtonAction.action = Callable(self, "_on_right_pressed")
	for i in slots.size():
		slots[i].pressed.connect(_on_slot_pressed.bind(i))
	fight_button.text = "Host or join" if Global.is_multiplayer_mode else "Start training"

	_build_spell_cards()
	_build_element_buttons()
	_restore_choices()
	_update_character_preview()
	update_ui_state()
	cards[detail_spell_id].grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_button_pressed()

# 同元素的法術排在一起
func _build_spell_cards() -> void:
	for element in Elements.ALL:
		for id in SpellRegistry.get_spell_list():
			if SpellRegistry.get_spell_element(id) == element:
				_add_spell_card(id)

func _add_spell_card(id: String) -> void:
	var card: SpellCard = SPELL_CARD.instantiate()
	card.setup(id)
	card.pressed.connect(_on_spell_button_pressed.bind(id))
	card.mouse_entered.connect(_show_detail.bind(id))
	card.focus_entered.connect(_show_detail.bind(id))
	%SpellGrid.add_child(card)
	cards[id] = card

# 還沒有法術的元素不能選
func _build_element_buttons() -> void:
	var usable: Array[String] = []
	for id in cards:
		usable.append(SpellRegistry.get_spell_element(id))
	for element in Elements.ALL:
		var button: Button = ELEMENT_BUTTON.instantiate()
		button.get_node("Icon").texture = Elements.get_icon(element)
		button.tooltip_text = element.capitalize()
		if element in usable:
			button.pressed.connect(_on_element_chosen.bind(element))
			element_buttons[element] = button
		else:
			button.disabled = true
			button.focus_mode = Control.FOCUS_NONE
			button.get_node("Icon").modulate = Color(1, 1, 1, 0.25)
			button.tooltip_text += " (no spells yet)"
		%ElementGrid.add_child(button)

func _restore_choices() -> void:
	var saved := [Global.spell_1, Global.spell_2, Global.spell_3]
	for i in slots.size():
		if cards.has(saved[i]) and not saved[i] in selected_spell_ids:
			selected_spell_ids[i] = saved[i]
	if element_buttons.has(Global.selected_element):
		selected_element = Global.selected_element
	character_list = CharacterRegistry.get_character_list()
	current_character_index = maxi(character_list.find(Global.selected_character), 0)
	_show_detail(selected_spell_ids[0] if selected_spell_ids[0] != "" else cards.keys()[0])

func _show_detail(id: String) -> void:
	detail_spell_id = id
	var info := SpellRegistry.get_spell_info(id)
	%DetailIcon.texture = SpellRegistry.get_spell_icon(id)
	%DetailName.text = info["name"]
	%DetailDescription.text = info["description"]
	%DetailDamage.text = info.get("damage", "-")
	%DetailCost.show_cost(info["mana_cost"])
	%DetailCooldown.text = "%s s" % String.num(info["cooldown"], 1).trim_suffix(".0")
	%DetailHint.text = "Click the card to remove it." if id in selected_spell_ids else "Click the card to add it."

func _on_spell_button_pressed(id: String) -> void:
	AudioManager.play_click_sound()
	var slot := selected_spell_ids.find(id)
	if slot != -1:
		selected_spell_ids[slot] = ""
	else:
		slot = selected_spell_ids.find("")
		if slot == -1:
			update_ui_state()
			notify_label.text = "All three slots are full. Click one below to empty it."
			return
		selected_spell_ids[slot] = id
		# 還沒選過元素時，先用第一個法術的元素
		if selected_element == "":
			selected_element = SpellRegistry.get_spell_element(id)
	update_ui_state()

func _on_slot_pressed(index: int) -> void:
	AudioManager.play_click_sound()
	selected_spell_ids[index] = ""
	update_ui_state()

func _on_element_chosen(element: String) -> void:
	AudioManager.play_click_sound()
	selected_element = element
	update_ui_state()

func update_ui_state() -> void:
	for i in slots.size():
		slots[i].show_spell(selected_spell_ids[i])
	for id in cards:
		var slot := selected_spell_ids.find(id)
		cards[id].set_slot(slots[slot].action if slot != -1 else "")
	for element in element_buttons:
		element_buttons[element].set_pressed_no_signal(element == selected_element)
	%ElementLabel.text = "Main element" if selected_element == "" else "Main element: %s" % selected_element.capitalize()
	_show_detail(detail_spell_id)

	var missing := selected_spell_ids.count("")
	fight_button.disabled = missing > 0 or selected_element == ""
	if missing > 0:
		notify_label.text = "Pick %d more %s." % [missing, "spell" if missing == 1 else "spells"]
	else:
		notify_label.text = "Pick your main element." if selected_element == "" else ""

func _save_choices() -> void:
	Global.spell_1 = selected_spell_ids[0]
	Global.spell_2 = selected_spell_ids[1]
	Global.spell_3 = selected_spell_ids[2]
	Global.selected_element = selected_element
	Global.save_config()

func _on_fight_pressed() -> void:
	_save_choices()
	get_tree().change_scene_to_file("res://scenes/games/game.tscn")

func _on_back_button_pressed() -> void:
	_save_choices()
	get_tree().change_scene_to_file("res://scenes/ui/modechoice.tscn")

func _on_left_pressed() -> void:
	current_character_index = wrapi(current_character_index - 1, 0, character_list.size())
	_update_character_preview()

func _on_right_pressed() -> void:
	current_character_index = wrapi(current_character_index + 1, 0, character_list.size())
	_update_character_preview()

func _update_character_preview() -> void:
	Global.selected_character = character_list[current_character_index]
	%PreviewSprite.texture = CharacterRegistry.get_character_texture(Global.selected_character)
	%CharacterName.text = CharacterRegistry.get_character_name(Global.selected_character)
