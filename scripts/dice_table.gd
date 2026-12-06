class_name DiceTable
extends Node3D

## Rolls every die under Dice, each from the ThrowPoints marker at the same index. Connect a UI Button: `button.pressed.connect(dice_table.roll_dice)`.

signal roll_started
signal roll_finished(results: PackedStringArray)

@export_range(1, 10) var dice_count: int = 5:
	set(value):
		dice_count = clampi(value, 1, 10)
@export var throw_speed: Vector2 = Vector2(5.0, 8.0)
@export var throw_lift: Vector2 = Vector2(1.0, 3.0)
@export var spin_speed: Vector2 = Vector2(12.0, 24.0)
@export var is_rolling: bool = false

@export var results: PackedStringArray = []

var _rolling_dice: Array[PhysicsDie] = []

@onready var dice: Array[Node] = $Dice.get_children()
@onready var throw_points: Array[Node] = $ThrowPoints.get_children()
@onready var roll_timeout: Timer = $RollTimeout
@onready var settle_guard: Timer = $SettleGuard


func _ready() -> void:
	for die: PhysicsDie in dice:
		die.sleeping_state_changed.connect(_try_finish_roll)
	_apply_dice_count()


func _apply_dice_count() -> void:
	var all_dice: Array[Node] = $Dice.get_children()
	for index: int in all_dice.size():
		var die: PhysicsDie = all_dice[index]
		die.visible = index < dice_count
		die.process_mode = Node.PROCESS_MODE_INHERIT if die.visible else Node.PROCESS_MODE_DISABLED
	dice = all_dice.slice(0, dice_count)
	results = _read_results()


## Throws every die from its ThrowPoints marker (along the marker's -Z).
## Returns false if a roll is already in progress; no roll is queued.
func roll_dice() -> bool:
	if is_rolling:
		return false
	_apply_dice_count()
	for index in range(dice.size()):
		_throw_die(index)
	_start_roll()
	return true


## Throws a single active die by its zero-based result index.
func reroll_die(index: int) -> bool:
	if is_rolling or index < 0 or index >= dice.size():
		return false
	_throw_die(index)
	_start_roll()
	return true


func _throw_die(index: int) -> void:
	var die: PhysicsDie = dice[index]
	var marker: Marker3D = throw_points[index]
	var launch_rotation := Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU)
	var start := Transform3D(launch_rotation, marker.global_position)
	var forward_speed := randf_range(throw_speed.x, throw_speed.y)
	var upward_speed := randf_range(throw_lift.x, throw_lift.y)
	var velocity := -marker.global_basis.z * forward_speed + Vector3.UP * upward_speed
	var spin_axis := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
	var spin := spin_axis * randf_range(spin_speed.x, spin_speed.y)
	die.freeze = false
	die.throw(start, velocity, spin)
	_rolling_dice.append(die)


func _start_roll() -> void:
	is_rolling = true
	settle_guard.start()
	roll_timeout.start()
	roll_started.emit()


## Finishes once the thrown dice sleep, or unconditionally once RollTimeout has fired.
func _try_finish_roll() -> void:
	if not is_rolling or not settle_guard.is_stopped():
		return
	var timed_out: bool = roll_timeout.is_stopped()
	if not timed_out and not _rolling_dice.all(func(die: PhysicsDie) -> bool: return die.sleeping):
		return
	is_rolling = false
	roll_timeout.stop()
	# Keep the displayed faces fixed until those dice are thrown again.
	for die: PhysicsDie in _rolling_dice:
		die.freeze = true
	_rolling_dice.clear()
	results = _read_results()
	roll_finished.emit(results.duplicate())


func _read_results() -> PackedStringArray:
	var faces: PackedStringArray = []
	for die: PhysicsDie in dice:
		faces.append(die.top_face_name())
	return faces
