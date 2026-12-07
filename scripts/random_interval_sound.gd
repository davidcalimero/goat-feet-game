class_name RandomIntervalSound
extends AudioStreamPlayer

## Plays its stream again and again after a random pause, e.g. distant whispers.

@export var min_interval: float = 14.0
@export var max_interval: float = 32.0
@export var min_pitch: float = 0.85
@export var max_pitch: float = 1.08


func _ready() -> void:
	_schedule()


func _schedule() -> void:
	await get_tree().create_timer(randf_range(min_interval, max_interval)).timeout
	pitch_scale = randf_range(min_pitch, max_pitch)
	play()
	_schedule()
