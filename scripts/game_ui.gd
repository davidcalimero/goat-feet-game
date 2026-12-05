extends Control

@onready var roll_button = $RollButton
@onready var dice_table =  get_parent()
@onready var displayResults = $DisplayResults
@onready var dialogue_label: Label = $DialogueBox/Label

@export var game_flow: GameFlow
@export var display_symbols : Array[TextureRect] 
@export var image_symbols : Array[Texture2D]
@export var meaning_symbols : Array[String]

var waiting_results = false

func _ready():
	roll_button.pressed.connect(_button_pressed)
	game_flow.state_changed.connect(_on_game_flow_state_changed)
	game_flow.progress_changed.connect(_on_game_flow_progress_changed)


func _button_pressed():
	if game_flow.is_game_over():
		displayResults.visible = false
		game_flow.start_game()
	else:
		game_flow.roll()
	
	
func _on_dice_table_roll_finished(results: PackedStringArray) -> void:
	var list = dice_table.results
	print("-----------------")
	for i : int in range (0, 5):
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


func _on_game_flow_state_changed(state: GameFlow.State) -> void:
	roll_button.visible = game_flow.can_roll() or state == GameFlow.State.WON
	roll_button.text = "Play Again" if game_flow.is_game_over() else "Roll Dice"
	if state == GameFlow.State.WON:
		dialogue_label.text = "You collected every offering. Welcome to my little cult!"
	elif state == GameFlow.State.LOST:
		dialogue_label.text = "Not enough %s... You remain here with me." % game_flow.current_phase().symbol.capitalize()


func _on_game_flow_progress_changed(collected: int, required: int, rolls_left: int) -> void:
	if collected == 0 and rolls_left == game_flow.current_phase().max_rolls:
		displayResults.visible = false
	dialogue_label.text = "Phase %d/%d: collect %d %s\nCollected %d/%d - rolls left: %d" % [
		game_flow.phase_index + 1, game_flow.phases.size(), required,
		game_flow.current_phase().symbol.capitalize(), collected, required, rolls_left]
