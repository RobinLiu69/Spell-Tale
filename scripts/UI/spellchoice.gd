extends Control

const SPELL_CARD := preload("res://scenes/ui/components/spell_card.tscn")
const ELEMENT_BUTTON := preload("res://scenes/ui/components/element_button.tscn")

@onready var fight_button: Button = %FightButton
@onready var notify_label: Label = %NotifyLabel
@onready var slots: Array[SpellSlot] = [%QSlot, %WSlot, %ESlot]

var selected_element := ""
var picks: Dictionary = {} # 元素 -> 三個技能鍵各放哪個法術，空字串代表還沒選。換來換去時會記得
var cards: Dictionary = {} # spell_id -> SpellCard，只有目前這個元素的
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

	_build_element_buttons()
	_restore_choices()
	_update_character_preview()
	cards[detail_spell_id].grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_button_pressed()

# 還沒有法術的元素不能選
func _build_element_buttons() -> void:
	for element in Elements.ALL:
		var button: Button = ELEMENT_BUTTON.instantiate()
		button.get_node("Icon").texture = Elements.get_icon(element)
		button.tooltip_text = Elements.RINGS[element]
		if SpellRegistry.get_spells_of(element).is_empty():
			button.disabled = true
			button.focus_mode = Control.FOCUS_NONE
			button.get_node("Icon").modulate = Color(1, 1, 1, 0.25)
			button.tooltip_text += " (no spells yet)"
		else:
			button.pressed.connect(_on_element_chosen.bind(element))
			element_buttons[element] = button
		%ElementRow.add_child(button)

func _restore_choices() -> void:
	character_list = CharacterRegistry.get_character_list()
	current_character_index = maxi(character_list.find(Global.selected_character), 0)

	var element := Global.selected_element
	if not element_buttons.has(element):
		element = element_buttons.keys()[0]
	var saved: Array[String] = ["", "", ""]
	for spell_id in [Global.spell_1, Global.spell_2, Global.spell_3]:
		if SpellRegistry.get_spell_element(spell_id) == element and not spell_id in saved:
			saved[saved.find("")] = spell_id
	picks[element] = saved
	_show_element(element)

func _show_element(element: String) -> void:
	selected_element = element
	_fill_picks()
	for other in element_buttons:
		element_buttons[other].set_pressed_no_signal(other == element)
	%RingName.text = Elements.RINGS[element]
	%RingEffect.text = "1 %s mana every %d s" % [element, ManaComponent.REGEN_INTERVAL]

	# 馬上移出畫面，不然刪除之前舊卡片還會收到滑鼠事件
	for card in cards.values():
		%SpellGrid.remove_child(card)
		card.queue_free()
	cards.clear()
	for id in SpellRegistry.get_spells_of(element):
		_add_spell_card(id)
	detail_spell_id = picks[element][0]
	update_ui_state()

# 空著的技能鍵先補上還沒選的法術，不想挑也可以直接開始
func _fill_picks() -> void:
	if not picks.has(selected_element):
		picks[selected_element] = ["", "", ""]
	var chosen: Array = picks[selected_element]
	for id in SpellRegistry.get_spells_of(selected_element):
		if "" in chosen and not id in chosen:
			chosen[chosen.find("")] = id

func _add_spell_card(id: String) -> void:
	var card: SpellCard = SPELL_CARD.instantiate()
	card.setup(id)
	card.pressed.connect(_on_spell_button_pressed.bind(id))
	card.mouse_entered.connect(_show_detail.bind(id))
	card.focus_entered.connect(_show_detail.bind(id))
	%SpellGrid.add_child(card)
	cards[id] = card

func _show_detail(id: String) -> void:
	detail_spell_id = id
	var info := SpellRegistry.get_spell_info(id)
	%DetailIcon.texture = SpellRegistry.get_spell_icon(id)
	%DetailName.text = info["name"]
	%DetailDescription.text = info["description"]
	%DetailDamage.text = info.get("damage", "-")
	%DetailCost.show_cost(info["mana_cost"])
	%DetailCooldown.text = "%s s" % String.num(info["cooldown"], 1).trim_suffix(".0")
	%DetailHint.text = "Click the card to remove it." if id in picks[selected_element] else "Click the card to add it."

func _on_spell_button_pressed(id: String) -> void:
	AudioManager.play_click_sound()
	var chosen: Array = picks[selected_element]
	var slot := chosen.find(id)
	if slot != -1:
		chosen[slot] = ""
	elif "" in chosen:
		chosen[chosen.find("")] = id
	else:
		update_ui_state()
		notify_label.text = "All three slots are full. Click one below to empty it."
		return
	update_ui_state()

func _on_slot_pressed(index: int) -> void:
	AudioManager.play_click_sound()
	picks[selected_element][index] = ""
	update_ui_state()

func _on_element_chosen(element: String) -> void:
	AudioManager.play_click_sound()
	_show_element(element)

func update_ui_state() -> void:
	var chosen: Array = picks[selected_element]
	for i in slots.size():
		slots[i].show_spell(chosen[i])
	for id in cards:
		var slot := chosen.find(id)
		cards[id].set_slot(slots[slot].action if slot != -1 else "")
	_show_detail(detail_spell_id)

	# 有的元素法術還不到三個，全部帶上就可以開始
	var picked := chosen.size() - chosen.count("")
	var missing := mini(slots.size(), cards.size()) - picked
	fight_button.disabled = missing > 0
	notify_label.text = "Pick %d more %s." % [missing, "spell" if missing == 1 else "spells"] if missing > 0 else ""

func _save_choices() -> void:
	var chosen: Array = picks[selected_element]
	Global.spell_1 = chosen[0]
	Global.spell_2 = chosen[1]
	Global.spell_3 = chosen[2]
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
	var info := CharacterRegistry.get_character_info(Global.selected_character)
	%PreviewSprite.texture = CharacterRegistry.get_character_texture(Global.selected_character)
	%CharacterName.text = info["name"]
	%PassiveName.text = info["passive"]
	%PassiveDescription.text = info["passive_description"]
