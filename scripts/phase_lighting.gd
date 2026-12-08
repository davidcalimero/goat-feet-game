class_name PhaseLighting
extends Node

## Fades the candlelight, ambient fill and backdrop to the current phase's mood.
## The phase_fade animation drives blend_weight; the endpoints come from the scene and the PhaseConfig.

@export var candles: Array[TableCandle] = []
@export var world_environment: WorldEnvironment
@export var background_tint: CanvasModulate
@export_range(0.0, 1.0) var blend_weight: float = 0.0:
	set(value):
		blend_weight = value
		if not _target_phase:
			return
		var environment: Environment = world_environment.environment
		environment.ambient_light_color = _start_ambient_color.lerp(_target_phase.ambient_color, value)
		environment.ambient_light_energy = lerpf(_start_ambient_energy, _target_phase.ambient_energy, value)
		background_tint.color = _start_background_tint.lerp(_target_phase.background_tint, value)
		for candle: TableCandle in candles:
			candle.blend_mood(value)

@onready var animation_player: AnimationPlayer = $AnimationPlayer

var _target_phase: PhaseConfig
var _start_ambient_color: Color
var _start_ambient_energy: float
var _start_background_tint: Color


func apply_phase(_phase_index: int, phase: PhaseConfig) -> void:
	var environment: Environment = world_environment.environment
	_start_ambient_color = environment.ambient_light_color
	_start_ambient_energy = environment.ambient_light_energy
	_start_background_tint = background_tint.color
	for candle: TableCandle in candles:
		candle.begin_mood(phase)
	_target_phase = phase
	animation_player.stop()
	animation_player.play(&"phase_fade")
	animation_player.advance(0)


func snap_to_phase(phase: PhaseConfig) -> void:
	apply_phase(0, phase)
	animation_player.advance(animation_player.current_animation_length)
