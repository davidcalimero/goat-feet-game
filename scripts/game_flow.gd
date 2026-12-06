class_name GameFlow
extends Node

## Runs the game using the symbol target and roll limit from each phase's config.
## UI: call roll() from the roll button and start_game() to restart; listen to the signals below.
## Pacts: between phases the flow enters PACT_SHOP and emits pact_shop_opened.
## The pact shop calls close_pact_shop() when the player is done.

enum State { IDLE, AWAITING_ROLL, ROLLING, END_PHASE, PACT_SHOP, BEGIN_NEW_PHASE, WON, LOST }

signal state_changed(state: State)
signal phase_started(phase_index: int, phase: PhaseConfig)
signal progress_changed(collected: int, required: int, rolls_left: int)
signal phase_completed(phase_index: int)
signal pact_shop_opened(next_phase_index: int)
signal game_won
signal game_lost(phase_index: int)

@export var dice_table: DiceTable
@export var phases: Array[PhaseConfig] = []
@export var start_on_ready: bool = true
## Each die showing the phase symbol counts this many times toward the objective.
@export_range(1.0, 5.0, 0.1) var dice_multiplier: float = 1.0

var state: State = State.IDLE
var phase_index: int = -1
var collected: int = 0
var rolls_left: int = 0


func _ready() -> void:
	dice_table.roll_finished.connect(_on_roll_finished)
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
	_start_phase(0)


func finish_loss_attack() -> void:
	if state == State.LOST:
		_start_phase(0)


## Rolls the dice for the current phase. Returns false when a roll is not allowed right now.
func roll() -> bool:
	if not can_roll() or not dice_table.roll_dice():
		return false
	rolls_left -= 1
	_set_state(State.ROLLING)
	return true

func ready_new_phase() -> void:
	if state != State.END_PHASE && state != State.PACT_SHOP:
		return
	_start_phase(phase_index + 1)

func enter_pact_shop() -> void:
	if state != State.END_PHASE:
		return
	_set_state(State.PACT_SHOP)
	pact_shop_opened.emit(phase_index + 1)

func close_pact_shop() -> void:
	if state != State.PACT_SHOP:
		return
	_start_phase(phase_index + 1)

func _start_phase(index: int) -> void:
	phase_index = index
	collected = 0
	var phase: PhaseConfig = current_phase()
	rolls_left = phase.max_rolls
	phase_started.emit(phase_index, phase)
	progress_changed.emit(collected, phase.required_count, rolls_left)
	_set_state(State.AWAITING_ROLL)


func _on_roll_finished(results: PackedStringArray) -> void:
	if state != State.ROLLING:
		return
	var phase: PhaseConfig = current_phase()
	collected += floori(results.count(phase.symbol) * dice_multiplier)
	progress_changed.emit(collected, phase.required_count, rolls_left)
	if collected >= phase.required_count:
		phase_completed.emit(phase_index)
		if phase_index == phases.size() - 1:
			_set_state(State.WON)
			game_won.emit()
			return
		_set_state(State.END_PHASE)
	elif rolls_left <= 0:
		_set_state(State.LOST)
		game_lost.emit(phase_index)
	else:
		_set_state(State.AWAITING_ROLL)


func _set_state(new_state: State) -> void:
	state = new_state
	state_changed.emit(state)
