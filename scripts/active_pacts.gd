extends VBoxContainer

@export var card_scene: PackedScene

@onready var cards: VBoxContainer = $Cards

var _flow: GameFlow
var _grimoire: Grimoire
var _blocking_panels: Array[Control] = []
var _cards: Dictionary[PactConfig, ActivePactCard] = {}


func _ready() -> void:
	$Fade.animation_finished.connect(_on_fade_finished)


func _on_fade_finished(_animation: StringName) -> void:
	if not visible:
		_refresh()


## blocking_panels hide the cards while shown (loss message, start screen); pulses replay afterwards.
func bind_flow(flow: GameFlow, grimoire: Grimoire, blocking_panels: Array[Control]) -> void:
	_flow = flow
	_grimoire = grimoire
	_blocking_panels = blocking_panels
	_grimoire.offers_page.visibility_changed.connect(_update_visibility)
	_grimoire.pacts_page.visibility_changed.connect(_update_visibility)
	for panel: Control in _blocking_panels:
		panel.visibility_changed.connect(_update_visibility)
	_flow.state_changed.connect(_update_visibility.unbind(1))
	_flow.phase_started.connect(_on_phase_started)
	_flow.dice_table.roll_started.connect(_on_roll_started)
	_flow.pact_triggered.connect(_on_pact_triggered)
	if _flow.pact_book:
		_flow.pact_book.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	if not _flow.pact_book:
		$Fade.set_shown(false)
		return
	var active: Array[PactConfig] = _flow.pact_book.active
	if active.is_empty() and not _cards.is_empty() and visible:
		$Fade.set_shown(false)
		return
	for pact: PactConfig in _cards.keys():
		if not active.has(pact):
			var card: ActivePactCard = _cards[pact]
			cards.remove_child(card)
			card.queue_free()
			_cards.erase(pact)
	for index: int in active.size():
		var pact: PactConfig = active[index]
		if not _cards.has(pact):
			var card: ActivePactCard = card_scene.instantiate()
			cards.add_child(card)
			card.show_pact(pact)
			_cards[pact] = card
		cards.move_child(_cards[pact], index)
	_update_visibility()


func _on_pact_triggered(pact: PactConfig, effects: int) -> void:
	_refresh()
	if _cards.has(pact):
		_cards[pact].trigger(effects)


func _on_phase_started(_index: int, _phase: PhaseConfig) -> void:
	_reset_feedback()
	_refresh()


func _reset_feedback() -> void:
	for card: ActivePactCard in _cards.values():
		card.reset_feedback()


func _on_roll_started() -> void:
	# Keep phase-setup pulses visible through the first throw.
	if _flow.phase_rolled:
		_reset_feedback()


func _update_visibility() -> void:
	var book_visible: bool = _grimoire.has_visible_pages()
	var game_over: bool = _flow.is_game_over()
	var blocked: bool = _blocking_panels.any(func(panel: Control) -> bool: return panel.visible)
	$Fade.set_shown(_flow.pact_book and not _flow.pact_book.active.is_empty()
		and not book_visible and not game_over and not blocked)
