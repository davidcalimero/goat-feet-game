class_name PactConfig
extends Resource

## A passive pact with the Lady. Positive numbers help the player, except required_change,
## where a negative number helps. Give every pact at least one blessing and one curse.

const SYMBOLS: PackedStringArray = ["sun", "moon", "chalice", "dagger", "tree_with_rope", "eye"]
const ICON_PATH: String = "res://assets/symbols/%s.png"
const ICON_SIZE: int = 24

@export var title: String = "Nameless Pact"
@export_multiline var lore: String = ""

@export_group("Run")
@export_range(-4, 4) var extra_dice: int = 0
@export_range(-5, 5) var extra_rolls: int = 0
@export_range(-3, 3) var rerolls_per_phase: int = 0
## Change to the number of symbols each phase needs. Negative is a blessing.
@export_range(-10, 10) var required_change: int = 0
## Added to the multiplier for collected from phase symbols, before flat Collected bonuses.
@export_range(-2.0, 2.0, 0.05) var multiplier_bonus: float = 0.0

@export_group("Collected")
## Added to collected on every kept roll.
@export_range(-5, 5) var per_roll: int = 0
## Added to collected when a kept roll has no phase symbol at all.
@export_range(-5, 5) var empty_roll: int = 0
## Each die showing this symbol adds symbol_value to collected (negative takes it away).
@export_enum("none", "sun", "moon", "chalice", "dagger", "tree_with_rope", "eye") var symbol: String = "none"
@export_range(-5, 5) var symbol_value: int = 0
## When a kept roll shows all of these symbols (in any dice), sequence_value is added to collected once.
## Repeat a symbol to require it more than once, e.g. ["dagger", "dagger"].
@export var sequence: PackedStringArray = []
@export_range(-10, 10) var sequence_value: int = 0
## When a kept roll shows all of these symbols, the run is lost on the spot.
@export var doom_sequence: PackedStringArray = []

@export_group("Lives")
## Lives taken once while this pact is active and given back when it's switched off.
@export_range(0, 3) var upkeep_lives: int = 0
## Lives gained (or lost) when a phase is completed.
@export_range(-3, 3) var phase_clear_lives: int = 0
## Each die showing this symbol gives life_symbol_value lives (negative takes them).
@export_enum("none", "sun", "moon", "chalice", "dagger", "tree_with_rope", "eye") var life_symbol: String = "none"
@export_range(-3, 3) var life_symbol_value: int = 0
## Lives gained (or lost) when the "sequence" above is rolled.
@export_range(-5, 5) var sequence_lives: int = 0


## How much this pact adds to (or takes from) collected for one kept roll.
func collected_bonus(results: PackedStringArray, phase_symbol: String) -> int:
	var bonus: int = per_roll
	if empty_roll != 0 and not results.has(phase_symbol):
		bonus += empty_roll
	if symbol != "none":
		bonus += results.count(symbol) * symbol_value
	if sequence_value != 0 and not sequence.is_empty() and _contains(results, sequence):
		bonus += sequence_value
	return bonus


## How many lives this pact gives (or takes) for one kept roll.
func lives_bonus(results: PackedStringArray) -> int:
	var bonus: int = 0
	if life_symbol != "none":
		bonus += results.count(life_symbol) * life_symbol_value
	if sequence_lives != 0 and not sequence.is_empty() and _contains(results, sequence):
		bonus += sequence_lives
	return bonus


func dooms(results: PackedStringArray) -> bool:
	return not doom_sequence.is_empty() and _contains(results, doom_sequence)


func blessings() -> PackedStringArray:
	return _describe(true)


func curses() -> PackedStringArray:
	return _describe(false)


static func _contains(results: PackedStringArray, needed_symbols: PackedStringArray) -> bool:
	var remaining: PackedStringArray = results.duplicate()
	for needed: String in needed_symbols:
		var index: int = remaining.find(needed)
		if index < 0:
			return false
		remaining.remove_at(index)
	return true


## BBCode lines for the grimoire; symbols are drawn as their icons.
func _describe(good: bool) -> PackedStringArray:
	var lines: PackedStringArray = []
	if extra_dice != 0 and (extra_dice > 0) == good:
		lines.append("%+d %s" % [extra_dice, "die" if absi(extra_dice) == 1 else "dice"])
	if extra_rolls != 0 and (extra_rolls > 0) == good:
		lines.append("%+d %s per phase" % [extra_rolls, "roll" if absi(extra_rolls) == 1 else "rolls"])
	if rerolls_per_phase != 0 and (rerolls_per_phase > 0) == good:
		lines.append("%+d %s per phase" % [rerolls_per_phase, "reroll" if absi(rerolls_per_phase) == 1 else "rerolls"])
	if required_change != 0 and (required_change < 0) == good:
		lines.append("Collected target: %+d" % required_change)
	if not is_zero_approx(multiplier_bonus) and (multiplier_bonus > 0.0) == good:
		var change: String = String.num(multiplier_bonus, 2)
		if multiplier_bonus > 0.0:
			change = "+" + change
		lines.append("Collected multiplier: %s (×%s from ×1)" % [change, String.num(maxf(0.0, 1.0 + multiplier_bonus), 2)])
	if per_roll != 0 and (per_roll > 0) == good:
		lines.append("Collected: %+d per kept roll" % per_roll)
	if empty_roll != 0 and (empty_roll > 0) == good:
		lines.append("Collected: %+d if no phase symbol" % empty_roll)
	if symbol != "none" and symbol_value != 0 and (symbol_value > 0) == good:
		lines.append("Collected: %+d per %s" % [symbol_value, icon(symbol)])
	if not sequence.is_empty() and sequence_value != 0 and (sequence_value > 0) == good:
		var icons: String = "".join(Array(sequence).map(icon))
		lines.append("Collected: %+d with %s" % [sequence_value, icons])
	if upkeep_lives > 0 and not good:
		lines.append("%s while active" % _lives(-upkeep_lives))
	if phase_clear_lives != 0 and (phase_clear_lives > 0) == good:
		lines.append("%s per phase completed" % _lives(phase_clear_lives))
	if life_symbol != "none" and life_symbol_value != 0 and (life_symbol_value > 0) == good:
		lines.append("Each %s: %s" % [icon(life_symbol), _lives(life_symbol_value)])
	if not sequence.is_empty() and sequence_lives != 0 and (sequence_lives > 0) == good:
		lines.append("%s rolled: %s" % ["".join(Array(sequence).map(icon)), _lives(sequence_lives)])
	if not good and not doom_sequence.is_empty():
		lines.append("%s rolled: game over" % "".join(Array(doom_sequence).map(icon)))
	return lines


static func _lives(amount: int) -> String:
	return "%+d %s" % [amount, "life" if absi(amount) == 1 else "lives"]


static func icon(symbol_name: String) -> String:
	return "[img=%dx%d]%s[/img]" % [ICON_SIZE, ICON_SIZE, ICON_PATH % symbol_name]
