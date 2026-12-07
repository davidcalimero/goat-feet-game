extends Control

const HEART_TEXTURE: Texture2D = preload("res://assets/UI/heart.png")
const EMPTY_HEART_TEXTURE: Texture2D = preload("res://assets/UI/heart_empty.png")
const HEART_SIZE: int = 34

@onready var roll_button = $RollButton

@onready var displayResults = $DisplayResults
@onready var displayMessage: Label = $DisplayResults/Message
@onready var message_animation: AnimationPlayer = $MessageAnimation

@onready var phases_panel = $Phases
@onready var phases_title = $Phases/Phase
@onready var phases_image = $Phases/Image

@onready var grimoire: Grimoire = $Grimoire
@onready var ui_stats: Control = $Stats
@onready var ui_phases = $Stats/Phase
@onready var ui_collected = $Stats/Collected
@onready var ui_total = $Stats/Total
@onready var ui_barra = $Stats/Barra
@onready var ui_rolls = $Stats/Rolls
@onready var ui_image_phase = $Stats/PhaseImage
@onready var collected_animation: AnimationPlayer = $CollectedAnimation
@onready var ui_lives_container: Control = $Lives
@onready var ui_lives: RichTextLabel = $Lives/Hearts

@onready var life_loss_animation: AnimationPlayer = $LifeLossAnimation
@onready var life_loss_audio: AudioStreamPlayer = $LifeLossSound
@onready var heartbeat_audio: AudioStreamPlayer = $HeartbeatSound
@onready var collection_audio: AudioStreamPlayer = $CollectionSound

@onready var message_end_panel = $MessageEnd
@onready var message_end_text: Label = $MessageEnd/Message

@onready var restart_panel = $Restart
@onready var restart_button = $Restart/Button

@export var game_flow: GameFlow
@export var image_symbols : Array[Texture2D]
@export var meaning_symbols : Array[String]

var is_new_phase = true
var _shown_collected: int = 0
var _show_stats: bool = false

func _ready():
	restart_button.pressed.connect(_restarting)
	roll_button.pressed.connect(_button_pressed)
	game_flow.state_changed.connect(_on_game_flow_state_changed)
	game_flow.progress_changed.connect(_on_game_flow_progress_changed)
	game_flow.roll_resolved.connect(_on_roll_resolved)
	game_flow.life_lost.connect(_on_life_lost)
	game_flow.collection_rolled.connect(_on_collection_rolled)
	phases_panel.visibility_changed.connect(_on_phases_visibility_changed)
	life_loss_animation.animation_finished.connect(_on_life_loss_animation_finished)
	grimoire.offers_page.visibility_changed.connect(_update_stats_visibility)
	grimoire.pacts_page.visibility_changed.connect(_update_stats_visibility)
	var pact_blockers: Array[Control] = [restart_panel, message_end_panel]
	$ActivePacts.bind_flow(game_flow, grimoire, pact_blockers)

func _restarting():
	restart_panel.visible = false

func _button_pressed():
	if game_flow.is_end_phase() :
		roll_button.text = "Roll Dice"
		game_flow.ready_new_phase()
		_message_new_phase()
	else:
		phases_panel.visible = false
		game_flow.roll()


func _on_roll_resolved(results: PackedStringArray) -> void:
	for die_index: int in results.size():
		if results[die_index] == game_flow.life_loss_symbol:
			game_flow.dice_table.dice[die_index].flash_life_loss()

	if game_flow.state == GameFlow.State.LOST:
		return

	var phase: PhaseConfig = game_flow.current_phase()
	if game_flow.collected >= game_flow.required_count:
		displayMessage.text = "You collected all for this phase!!"
		displayMessage.label_settings.font_color = phase.light_color
	elif game_flow.life_loss_symbol == "tree_with_rope" and results.has(game_flow.life_loss_symbol):
		displayMessage.text = "The bones show the tree.\nThe rope bites."
		displayMessage.label_settings.font_color = Color.SALMON
	elif game_flow.collected > 0:
		displayMessage.text = "You need to collect more %ss!" % phase.symbol
		displayMessage.label_settings.font_color = phase.light_color
	else:
		displayMessage.text = "Ohhh!! You've got nothing!!!"
		displayMessage.label_settings.font_color = Color.SALMON
	message_animation.play(&"message_in")


func _on_dice_table_roll_started() -> void:
	roll_button.visible = false
	_hide_results()
	message_end_panel.visible = false
	_set_stats_shown(true)
	ui_lives_container.visible = true


func _set_stats_shown(show_stats: bool) -> void:
	_show_stats = show_stats
	_update_stats_visibility()


func _update_stats_visibility() -> void:
	ui_stats.visible = _show_stats and not grimoire.has_visible_pages()


func _hide_results() -> void:
	if displayResults.visible and message_animation.current_animation != &"message_out":
		message_animation.play(&"message_out", 0.06)


func _on_phases_visibility_changed() -> void:
	if phases_panel.visible:
		ui_lives_container.visible = true


func _on_game_flow_state_changed(state: GameFlow.State) -> void:
	roll_button.visible = game_flow.can_roll()

	if state == GameFlow.State.END_PHASE:
		roll_button.visible = true
		roll_button.text = "Next Phase"
	elif state == GameFlow.State.AWAITING_ROLL:
		if is_new_phase:
			_message_new_phase()
		roll_button.text = "Roll Dice"
	if state == GameFlow.State.WON:
		message_end_panel.visible = false
		_set_stats_shown(false)
		ui_lives_container.visible = false
	elif state == GameFlow.State.LOST:
		message_animation.stop()
		displayResults.hide()
		message_end_panel.visible = true
		if not life_loss_animation.is_playing():
			_set_stats_shown(false)
			ui_lives_container.hide()
		if game_flow.lives <= 0:
			message_end_text.text = "The rope tightens...\nYou remain here with me."
		else:
			message_end_text.text = "Not enough %s...\nYou remain here with me." % game_flow.current_phase().symbol.capitalize()
		message_end_text.label_settings.font_color = Color.SALMON


## Second line of the loss speech, shown by the loss_message animation after the first one fades.
func show_restart_message() -> void:
	message_end_text.text = "Let's start again."


func _on_game_flow_progress_changed(collected: int, required: int, rolls_left: int) -> void:
	if collected == 0 and not game_flow.phase_rolled:
		_hide_results()

	for x : int in range(0, 6) :
		if meaning_symbols[x] == game_flow.current_phase().symbol:
			ui_image_phase.texture = image_symbols[x]

	ui_phases.text = "Phase %d/%d" % [game_flow.phase_index + 1, game_flow.phases.size()]
	ui_phases.label_settings.font_color = game_flow.current_phase().light_color
	ui_collected.label_settings.font_color = game_flow.current_phase().light_color
	if collected > _shown_collected:
		collected_animation.stop()
		collected_animation.play(&"collected")
	_shown_collected = collected
	ui_collected.text = "%d" % [collected]
	ui_total.label_settings.font_color = game_flow.current_phase().light_color
	ui_total.text = "%d" % [required]
	ui_barra.self_modulate = game_flow.current_phase().light_color
	ui_rolls.text = "%d\nrolls left!"% [rolls_left]
	
	var heart_count: int = maxi(game_flow.starting_lives, game_flow.lives)
	ui_lives.clear()
	for heart_index: int in heart_count:
		if heart_index > 0:
			if heart_index % 5 == 0:
				ui_lives.newline()
			else:
				ui_lives.add_text(" ")
		var heart: Texture2D = HEART_TEXTURE if heart_index < game_flow.lives else EMPTY_HEART_TEXTURE
		ui_lives.add_image(heart, HEART_SIZE, HEART_SIZE)

func _on_collection_rolled(die_index: int) -> void:
	game_flow.dice_table.dice[die_index].flash_collection()
	if not collection_audio.playing:
		collection_audio.play()


func _on_life_lost(_die_index: int, lives_remaining: int) -> void:
	life_loss_animation.stop()
	life_loss_animation.play(&"life_lost")
	life_loss_audio.pitch_scale = randf_range(0.78, 0.92)
	life_loss_audio.play()
	if lives_remaining == 1:
		heartbeat_audio.play()


func _on_life_loss_animation_finished(_animation: StringName) -> void:
	if game_flow.state == GameFlow.State.LOST:
		_set_stats_shown(false)
		ui_lives_container.hide()


func _message_new_phase() -> void :
	is_new_phase = false
	phases_panel.visible = true
	phases_title.text = "PHASE %s" % [GameFlow.RomNumber.keys()[game_flow.phase_index]]
	phases_title.label_settings.font_color = game_flow.current_phase().light_color 
	for x : int in range(0, 6) :
		if meaning_symbols[x] == game_flow.current_phase().symbol:
			phases_image.texture = image_symbols[x]
