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

@onready var dice: Array[Node] = $Dice.get_children()
@onready var throw_points: Array[Node] = $ThrowPoints.get_children()
@onready var roll_timeout: Timer = $RollTimeout
@onready var settle_guard: Timer = $SettleGuard
@onready var burn_sound: AudioStreamPlayer = $DiceBurnSound

var _burning: bool = false


func _ready() -> void:
	for die: PhysicsDie in dice:
		die.sleeping_state_changed.connect(_try_finish_roll)
	await RenderingServer.frame_post_draw
	clear_dice()


## Leaves the table empty until the next throw without changing the configured dice count.
func clear_dice() -> void:
	_apply_dice_count(0)


func _apply_dice_count(active_count: int) -> void:
	var all_dice: Array[Node] = $Dice.get_children()
	for index: int in all_dice.size():
		var die: PhysicsDie = all_dice[index]
		die.visible = index < active_count
		die.set_deferred(&"process_mode", Node.PROCESS_MODE_INHERIT if die.visible else Node.PROCESS_MODE_DISABLED)
	dice = all_dice.slice(0, active_count)


## Burns any dice from the previous roll, then throws from the markers (along -Z).
## Returns false if a roll is already in progress; no roll is queued.
func roll_dice() -> bool:
	if is_rolling:
		return false
	is_rolling = true
	if dice.is_empty():
		_launch_dice()
	else:
		_burn_previous_dice()
	roll_started.emit()
	return true


func _burn_previous_dice() -> void:
	_burning = true
	burn_sound.play()
	for die: PhysicsDie in dice:
		die.burn()
	var last_die: PhysicsDie = dice.back()
	await last_die.feedback_animation.animation_finished
	_launch_dice.call_deferred()


func _launch_dice() -> void:
	_burning = false
	_apply_dice_count(dice_count)
	for index in range(dice.size()):
		_throw_die(index)
	settle_guard.start()
	roll_timeout.start()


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


## Finishes once the thrown dice sleep, or unconditionally once RollTimeout has fired.
func _try_finish_roll() -> void:
	if not is_rolling or _burning or not settle_guard.is_stopped():
		return
	var timed_out: bool = roll_timeout.is_stopped()
	if not timed_out and not dice.all(func(die: PhysicsDie) -> bool: return die.sleeping):
		return
	is_rolling = false
	roll_timeout.stop()
	# Keep the displayed faces fixed until those dice are thrown again.
	for die: PhysicsDie in dice:
		die.freeze = true
	roll_finished.emit(_read_results())


func _read_results() -> PackedStringArray:
	var faces: PackedStringArray = []
	for die: PhysicsDie in dice:
		faces.append(die.top_face_name())
	return faces
