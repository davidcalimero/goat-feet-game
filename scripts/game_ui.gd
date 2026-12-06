extends Control

@onready var roll_button = $RollButton
@onready var dice_table =  get_parent()
@onready var dialogue_label: Label = $DialogueBox/Label

@onready var displayResults = $DisplayResults
@onready var displayMessage = $DisplayResults/Message

@onready var phases_panel = $Phases
@onready var phases_title = $Phases/Phase
@onready var phases_image = $Phases/Image

@onready var ui_stats = $Stats
@onready var ui_phases = $Stats/Phase
@onready var ui_collected = $Stats/Collected
@onready var ui_rolls = $Stats/Rolls
@onready var ui_image_phase = $Stats/PhaseImage

@onready var message_end_panel = $MessageEnd
@onready var message_end_text = $MessageEnd/message

@onready var restart_panel = $Restart
@onready var restart_button = $Restart/Button

@export var game_flow: GameFlow
@export var display_symbols : Array[TextureRect] 
@export var image_symbols : Array[Texture2D]
@export var meaning_symbols : Array[String]

var waiting_results = false
var is_new_phase = true
var is_restarting = false

func _ready():
	restart_button.pressed.connect(_restarting)
	roll_button.pressed.connect(_button_pressed)
	game_flow.state_changed.connect(_on_game_flow_state_changed)
	game_flow.progress_changed.connect(_on_game_flow_progress_changed)
	for index: int in display_symbols.size():
		var icon: TextureRect = display_symbols[index]
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var slot: Control = icon.get_parent()
		slot.gui_input.connect(_on_die_slot_input.bind(index))

func _restarting():
	restart_panel.visible = false

func _button_pressed():
	if is_restarting:
		message_end_panel.visible = false
		is_restarting = false
		restart_panel.visible = true
		roll_button.text = "Roll Dice"
		_message_new_phase()	
	elif game_flow.is_end_phase() :
		roll_button.text = "Roll Dice"
		game_flow.ready_new_phase()
		_message_new_phase()
	elif game_flow.state == GameFlow.State.REVIEWING_ROLL:
		game_flow.keep_roll()
	else:
		phases_panel.visible = false
		game_flow.roll()


func _on_die_slot_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if game_flow.reroll_die(index):
			accept_event()


func _on_dice_table_roll_finished(results: PackedStringArray) -> void:
	var list = dice_table.results
	print("-----------------")
	for i : int in range (0, display_symbols.size()):
		display_symbols[i].get_parent().visible = i < list.size()
	$DisplayResults/ExtraRow.visible = list.size() > 5
	for i : int in range (0, list.size()):
		for x : int in range(0, 6) :
			if meaning_symbols[x] == list[i] :
				#print(meaning_symbols[x], " ", list[i])
				display_symbols[i].texture = image_symbols[x]
				#print(display_symbols[i].texture.resource_name)
				break
	displayResults.visible = true


func _on_dice_table_roll_started() -> void:
	waiting_results = true
	roll_button.visible = false
	displayResults.visible = false
	message_end_panel.visible = false
	ui_stats.visible = true


func _on_game_flow_state_changed(state: GameFlow.State) -> void:
	var reviewing: bool = state == GameFlow.State.REVIEWING_ROLL
	roll_button.visible = game_flow.can_roll() or reviewing
	for icon: TextureRect in display_symbols:
		var slot: Control = icon.get_parent()
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if reviewing else Control.CURSOR_ARROW
	
	if state == GameFlow.State.END_PHASE:
		print("Message box, collected and do you want to enter pact shop?")
		roll_button.visible = true
		roll_button.text = "Next Phase"
	elif reviewing:
		roll_button.text = "Keep Roll"
		displayMessage.text = "Click a result icon to reroll (%d left)." % game_flow.rerolls_left
		displayMessage.label_settings.font_color = game_flow.current_phase().light_color
	elif state == GameFlow.State.AWAITING_ROLL:
		if is_new_phase:
			_message_new_phase()
		roll_button.text = "Roll Dice"
	if state == GameFlow.State.WON:
		message_end_panel.visible = false
		ui_stats.visible = false
	elif state == GameFlow.State.LOST:
		message_end_panel.visible = true
		ui_stats.visible = false
		message_end_text.text = "Not enough %s... \nYou remain here with me." % game_flow.current_phase().symbol.capitalize()
		message_end_text.label_settings.font_color = Color.RED
		roll_button.text = "Nooooo!!!"
		is_restarting = true
		

func _on_game_flow_progress_changed(collected: int, required: int, rolls_left: int) -> void:
	if collected == 0 and rolls_left == game_flow.current_phase().max_rolls:
		displayResults.visible = false

	for x : int in range(0, 6) :
		if meaning_symbols[x] == game_flow.current_phase().symbol:
			ui_image_phase.texture = image_symbols[x]
	
	if collected < required && collected > 0 : displayMessage.text = "You need to collected %d more %s" % [required - collected, game_flow.current_phase().symbol.capitalize()] 
	elif collected >= required :displayMessage.text = "You collected all for this phase!!"
	else :  displayMessage.text = "Ohhh!! You've got nothing!!!" 
	if collected == 0 : displayMessage.label_settings.font_color = Color.RED 
	else: displayMessage.label_settings.font_color = game_flow.current_phase().light_color 
	
	
	ui_phases.label_settings.font_color = game_flow.current_phase().light_color
	ui_phases.text = "Phase %d/%d" % [game_flow.phase_index + 1, game_flow.phases.size()]
	ui_collected.text = "collect %d %s\nCollected %d/%d" % [required, game_flow.current_phase().symbol.capitalize(), collected, required]
	ui_rolls.text = "%d   \nrolls left"% [rolls_left]

func _message_new_phase() -> void :
	is_new_phase = false
	phases_panel.visible = true
	phases_title.text = game_flow.current_phase().symbol.capitalize()
	phases_title.label_settings.font_color = game_flow.current_phase().light_color 
	for x : int in range(0, 6) :
		if meaning_symbols[x] == game_flow.current_phase().symbol:
			phases_image.texture = image_symbols[x]
