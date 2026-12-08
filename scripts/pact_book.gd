class_name PactBook
extends Node

## Holds every pact the player can make with the Lady and which ones are owned and active.
## Owned pacts survive losses; they only reset when the game is restarted.

signal changed
signal pact_choice_made

## Every pact that can be offered. Add or tweak .tres files in data/pacts/.
@export var pool: Array[PactConfig] = []
@export_range(1, 6) var offer_count: int = 3
@export_range(1, 5) var max_active: int = 2

var owned: Array[PactConfig] = []
var active: Array[PactConfig] = []
var offers: Array[PactConfig] = []


func _ready() -> void:
	for pact: PactConfig in pool:
		if pact.blessings().is_empty() or pact.curses().is_empty():
			push_warning("Pact '%s' needs at least one blessing and one curse." % pact.title)


## Picks a fresh random set of pacts the player does not own yet.
func roll_offers() -> void:
	offers = pool.filter(func(pact: PactConfig) -> bool: return not owned.has(pact))
	offers.shuffle()
	offers = offers.slice(0, offer_count)
	changed.emit()


## Forgets every owned, active and offered pact, for a brand-new game.
func reset() -> void:
	owned.clear()
	active.clear()
	offers.clear()
	changed.emit()


func clear_offers() -> void:
	offers.clear()
	changed.emit()


## Takes one of the offered pacts. Only one can be taken per offer.
func acquire(pact: PactConfig) -> bool:
	if not offers.has(pact):
		return false
	owned.append(pact)
	offers.clear()
	if active.size() < max_active:
		active.append(pact)
	changed.emit()
	pact_choice_made.emit()
	return true


## Turns an owned pact on or off. When all slots are full, the oldest active pact is replaced.
func toggle_active(pact: PactConfig) -> void:
	if active.has(pact):
		active.erase(pact)
	elif owned.has(pact):
		if active.size() >= max_active:
			active.pop_front()
		active.append(pact)
	else:
		return
	changed.emit()
	pact_choice_made.emit()


func total(property: StringName) -> float:
	var sum: float = 0.0
	for pact: PactConfig in active:
		sum += pact.get(property)
	return sum
