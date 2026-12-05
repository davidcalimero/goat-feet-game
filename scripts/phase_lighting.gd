class_name PhaseLighting
extends Node

## Fades the scene's lights and background tint to the mood of the current phase.
## Connect GameFlow.phase_started to apply_phase().

@export var key_light: Light3D
@export var world_environment: WorldEnvironment
@export var background_tint: CanvasModulate
@export var transition_time: float = 1.5

var _tween: Tween


func apply_phase(_phase_index: int, phase: PhaseConfig) -> void:
	if _tween:
		_tween.kill()
	var environment: Environment = world_environment.environment
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(key_light, "light_color", phase.light_color, transition_time)
	_tween.tween_property(key_light, "light_energy", phase.light_energy, transition_time)
	_tween.tween_property(environment, "ambient_light_color", phase.ambient_color, transition_time)
	_tween.tween_property(environment, "ambient_light_energy", phase.ambient_energy, transition_time)
	_tween.tween_property(background_tint, "color", phase.background_tint, transition_time)
