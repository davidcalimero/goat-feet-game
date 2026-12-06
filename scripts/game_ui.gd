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
@onready var ui_lives = $Stats/Lives
@onready var ui_image_phase = $Stats/PhaseImage
@onready var life_vignette: ColorRect = $LifeVignette
@onready var life_loss_audio: AudioStreamPlayer = $LifeLossSound
@onready var heartbeat_audio: AudioStreamPlayer = $HeartbeatSound
@onready var lady: Sprite2D = dice_table.get_node("BackgroundLayer/Lady")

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
var _life_counter_tween: Tween
var _vignette_tween: Tween
var _lady_tween: Tween
var _pending_life_popup_count: int = 0
var _life_popup_queued: bool = false
var _lives_position: Vector2
var _lady_position: Vector2
var _lady_modulate: Color

func _ready():
	restart_button.pressed.connect(_restarting)
	roll_button.pressed.connect(_button_pressed)
	game_flow.state_changed.connect(_on_game_flow_state_changed)
	game_flow.progress_changed.connect(_on_game_flow_progress_changed)
	game_flow.life_lost.connect(_on_life_lost)
	_lives_position = ui_lives.position
	_lady_position = lady.position
	_lady_modulate = lady.modulate
	heartbeat_audio.stream = _make_heartbeat_stream()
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
		if game_flow.lives <= 0:
			message_end_text.text = "The rope tightens... \nYou remain here with me."
		else:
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
	var heart_count: int = maxi(game_flow.starting_lives, game_flow.lives)
	var hearts: String = ""
	for heart_index: int in heart_count:
		if heart_index > 0:
			hearts += "\n" if heart_index % 5 == 0 else " "
		hearts += "♥" if heart_index < game_flow.lives else "♡"
	ui_lives.text = hearts

func _on_life_lost(die_index: int, lives_remaining: int) -> void:
	var dice: Array[Node] = dice_table.get_node("Dice").get_children()
	if die_index >= 0 and die_index < dice.size():
		var die: PhysicsDie = dice[die_index] as PhysicsDie
		if die:
			die.flash_life_loss()
	_animate_life_counter()
	_pending_life_popup_count += 1
	if not _life_popup_queued:
		_life_popup_queued = true
		call_deferred("_show_pending_life_loss_popup")
	_flash_life_vignette()
	_react_lady()
	life_loss_audio.pitch_scale = randf_range(0.78, 0.92)
	life_loss_audio.play()
	if lives_remaining == 1:
		heartbeat_audio.play()


func _animate_life_counter() -> void:
	if _life_counter_tween and _life_counter_tween.is_running():
		_life_counter_tween.kill()
	ui_lives.position = _lives_position
	ui_lives.modulate = Color.WHITE
	var origin: Vector2 = _lives_position
	_life_counter_tween = create_tween()
	_life_counter_tween.tween_property(ui_lives, "position", origin + Vector2(7, 0), 0.045)
	_life_counter_tween.tween_property(ui_lives, "position", origin + Vector2(-7, 0), 0.045)
	_life_counter_tween.tween_property(ui_lives, "position", origin + Vector2(4, 0), 0.045)
	_life_counter_tween.tween_property(ui_lives, "position", origin, 0.08)
	_life_counter_tween.parallel().tween_property(ui_lives, "modulate", Color(1.0, 0.2, 0.18), 0.08)
	_life_counter_tween.tween_property(ui_lives, "modulate", Color.WHITE, 0.18)


func _show_pending_life_loss_popup() -> void:
	var amount: int = _pending_life_popup_count
	_pending_life_popup_count = 0
	_life_popup_queued = false
	_spawn_life_loss_popup(amount)


func _spawn_life_loss_popup(amount: int) -> void:
	var popup: Label = Label.new()
	popup.text = "-%d" % amount
	popup.size = Vector2(72, 48)
	popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup.add_theme_font_size_override("font_size", 34)
	popup.add_theme_color_override("font_color", Color(1.0, 0.16, 0.12))
	popup.add_theme_color_override("font_outline_color", Color(0.08, 0.0, 0.0))
	popup.add_theme_constant_override("outline_size", 3)
	add_child(popup)
	popup.global_position = ui_lives.global_position + Vector2(ui_lives.size.x * 0.7, 10)
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(popup, "position:y", popup.position.y - 54, 0.65)
	tween.tween_property(popup, "modulate:a", 0.0, 0.65)
	tween.chain().tween_callback(popup.queue_free)


func _flash_life_vignette() -> void:
	if _vignette_tween and _vignette_tween.is_running():
		_vignette_tween.kill()
	var material: ShaderMaterial = life_vignette.material as ShaderMaterial
	material.set_shader_parameter("pulse", 0.0)
	life_vignette.visible = true
	_vignette_tween = create_tween()
	_vignette_tween.tween_property(material, "shader_parameter/pulse", 0.8, 0.06)
	_vignette_tween.tween_property(material, "shader_parameter/pulse", 0.0, 0.38)
	_vignette_tween.tween_callback(func() -> void: life_vignette.visible = false)


func _react_lady() -> void:
	if _lady_tween and _lady_tween.is_running():
		_lady_tween.kill()
	lady.position = _lady_position
	lady.modulate = _lady_modulate
	_lady_tween = create_tween()
	_lady_tween.set_parallel()
	_lady_tween.tween_property(lady, "modulate", Color(1.0, 0.38, 0.34), 0.08)
	_lady_tween.tween_property(lady, "position", _lady_position + Vector2(0, 5), 0.07)
	_lady_tween.chain().tween_property(lady, "position", _lady_position - Vector2(0, 2), 0.07)
	_lady_tween.chain().tween_property(lady, "position", _lady_position, 0.2)
	_lady_tween.parallel().tween_property(lady, "modulate", _lady_modulate, 0.34)


func _make_heartbeat_stream() -> AudioStreamWAV:
	const SAMPLE_RATE: int = 22050
	const DURATION: float = 0.62
	var sample_count: int = int(SAMPLE_RATE * DURATION)
	var samples: PackedByteArray = PackedByteArray()
	samples.resize(sample_count * 2)
	for sample_index: int in sample_count:
		var time: float = float(sample_index) / SAMPLE_RATE
		var value: float = 0.0
		for beat_start: float in [0.0, 0.22]:
			var beat_time: float = time - beat_start
			if beat_time >= 0.0 and beat_time < 0.14:
				var progress: float = beat_time / 0.14
				var envelope: float = pow(1.0 - progress, 2.0)
				var frequency: float = lerpf(68.0, 46.0, progress)
				value += sin(TAU * frequency * beat_time) * envelope * 0.42
		samples.encode_s16(sample_index * 2, clampi(roundi(value * 32767.0), -32768, 32767))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = samples
	return stream


func _message_new_phase() -> void :
	is_new_phase = false
	phases_panel.visible = true
	phases_title.text = game_flow.current_phase().symbol.capitalize()
	phases_title.label_settings.font_color = game_flow.current_phase().light_color 
	for x : int in range(0, 6) :
		if meaning_symbols[x] == game_flow.current_phase().symbol:
			phases_image.texture = image_symbols[x]
