class_name PhaseLighting
extends Node

## Fades the scene's lights and background tint to the mood of the current phase.
## Connect GameFlow.phase_started to apply_phase().

@export var key_light: Light3D
@export var world_environment: WorldEnvironment
@export var background_tint: CanvasModulate
## Driven by the phase_fade animation; the endpoints come from the current scene and phase.
@export_range(0.0, 1.0) var blend_weight: float = 0.0:
	set(value):
		blend_weight = value
		if not _target_phase:
			return
		var environment: Environment = world_environment.environment
		key_light.light_color = _start_light_color.lerp(_target_phase.light_color, value)
		key_light.light_energy = lerpf(_start_light_energy, _target_phase.light_energy, value)
		environment.ambient_light_color = _start_ambient_color.lerp(_target_phase.ambient_color, value)
		environment.ambient_light_energy = lerpf(_start_ambient_energy, _target_phase.ambient_energy, value)
		background_tint.color = _start_background_tint.lerp(_target_phase.background_tint, value)

@onready var animation_player: AnimationPlayer = $AnimationPlayer

var _target_phase: PhaseConfig
var _start_light_color: Color
var _start_light_energy: float
var _start_ambient_color: Color
var _start_ambient_energy: float
var _start_background_tint: Color


func apply_phase(_phase_index: int, phase: PhaseConfig) -> void:
	var environment: Environment = world_environment.environment
	_start_light_color = key_light.light_color
	_start_light_energy = key_light.light_energy
	_start_ambient_color = environment.ambient_light_color
	_start_ambient_energy = environment.ambient_light_energy
	_start_background_tint = background_tint.color
	_target_phase = phase
	animation_player.stop()
	animation_player.play(&"phase_fade")
	animation_player.advance(0)
