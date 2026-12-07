class_name GameFlow
extends Node

## Runs the game using the symbol target and roll limit from each phase's config.
## UI: call roll() from the roll button and start_game() to restart; listen to the signals below.
## Pacts: every phase except the very first one of a fresh run offers new pacts from pact_book.
## After a loss the retry run offers pacts straight away.
## Active pacts change the phase until its first roll, and are applied to rolls and scoring.
## Lives: every life_loss_symbol that lands costs a life; the run is lost at 0 lives.

enum State { IDLE, AWAITING_ROLL, ROLLING, END_PHASE, WON, LOST }
enum RomNumber { I, II, III, IV, V, VI}

signal state_changed(state: State)
signal phase_started(phase_index: int, phase: PhaseConfig)
signal progress_changed(collected: int, required: int, rolls_left: int)
signal roll_resolved(results: PackedStringArray)
signal phase_completed(phase_index: int)
signal game_won
signal game_lost(phase_index: int)
signal life_lost(die_index: int, lives_remaining: int)
signal collection_rolled(die_index: int)
signal pact_triggered(pact: PactConfig, effects: int)

@export var dice_table: DiceTable
@export var pact_book: PactBook
@export var phases: Array[PhaseConfig] = []
@export var start_on_ready: bool = true
## Each die showing the phase symbol counts this many times toward the objective.
@export_range(1.0, 5.0, 0.1) var dice_multiplier: float = 1.0
@export_range(1, 10, 1, "or_greater") var starting_lives: int = 3
## Each die that lands on this symbol costs one life.
@export_enum("sun", "moon", "chalice", "dagger", "tree_with_rope", "eye") var life_loss_symbol: String = "tree_with_rope"

var state: State = State.IDLE
var phase_index: int = -1
var collected: int = 0
var rolls_left: int = 0
var lives: int = 0
var _upkeep_taken: int = 0
## Symbols needed this phase, after pacts.
var required_count: int = 0
## True once the current phase has been rolled; pacts are locked from then on.
var phase_rolled: bool = false
var _base_dice_count: int = 0
var _pacts_unlocked: bool = false
## True when the current phase lets the player take and switch pacts.
var pacts_available: bool = false


func _ready() -> void:
	dice_table.roll_finished.connect(_on_roll_finished)
	_base_dice_count = dice_table.dice_count
	if pact_book:
		pact_book.changed.connect(_on_pacts_changed)
	if start_on_ready:
		start_game.call_deferred()


func current_phase() -> PhaseConfig:
	if phase_index < 0 or phase_index >= phases.size():
		return null
	return phases[phase_index]


func can_roll() -> bool:
	return state == State.AWAITING_ROLL


func is_game_over() -> bool:
	return state == State.WON or state == State.LOST

func is_end_phase() -> bool:
	return state == State.END_PHASE


func start_game() -> void:
	if state == State.ROLLING or state == State.LOST:
		return
	dice_table.clear_dice()
	_start_run()


func finish_loss_attack() -> void:
	if state == State.LOST:
		_start_run(true)


## Rolls the dice for the current phase. Returns false when a roll is not allowed right now.
func roll() -> bool:
	if not can_roll() or not dice_table.roll_dice():
		return false
	rolls_left -= 1
	phase_rolled = true
	_set_state(State.ROLLING)
	return true


func ready_new_phase() -> void:
	if state != State.END_PHASE:
		return
	_start_phase(phase_index + 1)


func _start_run(pacts_unlocked: bool = false) -> void:
	lives = starting_lives
	_upkeep_taken = 0
	_pacts_unlocked = pacts_unlocked
	_start_phase(0)


func _start_phase(index: int) -> void:
	phase_index = index
	collected = 0
	phase_rolled = false
	pacts_available = _pacts_unlocked
	if pact_book:
		if _pacts_unlocked:
			pact_book.roll_offers()
		else:
			pact_book.clear_offers()
	_pacts_unlocked = true
	phase_started.emit(phase_index, current_phase())
	_apply_pacts()
	if lives <= 0:
		_lose()
		return
	_set_state(State.AWAITING_ROLL)


func _apply_pacts() -> void:
	var phase: PhaseConfig = current_phase()
	required_count = maxi(1, phase.required_count + _pact_total(&"required_change"))
	rolls_left = maxi(1, phase.max_rolls + _pact_total(&"extra_rolls"))
	dice_table.dice_count = _base_dice_count + _pact_total(&"extra_dice")
	_sync_upkeep_lives()
	progress_changed.emit(collected, required_count, rolls_left)
	if pact_book:
		for pact: PactConfig in pact_book.active:
			_report_pact(pact, pact.phase_effects())


## Active pacts hold upkeep_lives; switching them off gives those lives back.
func _sync_upkeep_lives() -> void:
	lives += _upkeep_taken
	_upkeep_taken = maxi(0, _pact_total(&"upkeep_lives"))
	lives -= _upkeep_taken


func _on_pacts_changed() -> void:
	if state == State.AWAITING_ROLL and not phase_rolled:
		_apply_pacts()
		if lives <= 0:
			_lose()


func _pact_total(property: StringName) -> int:
	return roundi(pact_book.total(property)) if pact_book else 0


func _on_roll_finished(results: PackedStringArray) -> void:
	if state != State.ROLLING:
		return
	for die_index: int in results.size():
		_apply_die_result(die_index, results[die_index])
	if lives <= 0:
		_lose()
	else:
		_score_roll(results)
	roll_resolved.emit(results)


func _apply_die_result(die_index: int, symbol: String) -> void:
	if symbol == life_loss_symbol:
		_lose_life(die_index)
	elif symbol == current_phase().symbol:
		collection_rolled.emit(die_index)


func _lose_life(die_index: int) -> void:
	if lives <= 0:
		return
	lives = maxi(0, lives - 1)
	life_lost.emit(die_index, lives)
	progress_changed.emit(collected, required_count, rolls_left)


func _score_roll(results: PackedStringArray) -> void:
	var phase: PhaseConfig = current_phase()
	var phase_symbol_count: int = results.count(phase.symbol)
	var collected_multiplier: float = dice_multiplier
	var collected_bonus: int = 0
	var doomed: bool = false
	if pact_book:
		collected_multiplier = maxf(0.0, collected_multiplier + pact_book.total(&"multiplier_bonus"))
		for pact: PactConfig in pact_book.active:
			collected_bonus += pact.collected_bonus(results, phase.symbol)
			doomed = doomed or pact.dooms(results)
	if pact_book:
		for pact: PactConfig in pact_book.active:
			lives += pact.lives_bonus(results)
	if doomed:
		lives = 0
	collected = maxi(0, collected + floori(phase_symbol_count * collected_multiplier) + collected_bonus)
	if lives > 0 and collected >= required_count:
		lives = maxi(1, lives + _pact_total(&"phase_clear_lives"))
	if pact_book:
		var phase_cleared: bool = lives > 0 and collected >= required_count
		for pact: PactConfig in pact_book.active:
			_report_pact(pact, pact.roll_effects(results, phase.symbol, phase_cleared))
	progress_changed.emit(collected, required_count, rolls_left)
	if lives <= 0:
		_lose()
	elif collected >= required_count:
		phase_completed.emit(phase_index)
		if phase_index == phases.size() - 1:
			_set_state(State.WON)
			game_won.emit()
			return
		_set_state(State.END_PHASE)
	elif rolls_left <= 0:
		_lose()
	else:
		_set_state(State.AWAITING_ROLL)


func _report_pact(pact: PactConfig, effects: int) -> void:
	if effects != PactConfig.Effect.NONE:
		pact_triggered.emit(pact, effects)


func _lose() -> void:
	lives = maxi(0, lives)
	progress_changed.emit(collected, required_count, rolls_left)
	_set_state(State.LOST)
	game_lost.emit(phase_index)


func _set_state(new_state: State) -> void:
	state = new_state
	state_changed.emit(state)
