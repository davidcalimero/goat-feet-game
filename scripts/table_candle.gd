class_name TableCandle
extends Node3D

@export_range(0.0, 2.0, 0.01) var mood_strength: float = 1.0

@onready var _light: OmniLight3D = $Flame/Light
@onready var _flame: Sprite3D = $Flame/Sprite

var _start_light_color: Color
var _start_flame_color: Color
var _target_light_color: Color
var _target_flame_color: Color


func begin_mood(phase: PhaseConfig) -> void:
	_start_light_color = _light.light_color
	_start_flame_color = _flame.modulate
	# Scale brightness in linear color so the flicker animation can keep driving light_energy.
	_target_light_color = (phase.light_color.srgb_to_linear() * (phase.light_energy * mood_strength)).linear_to_srgb()
	_target_light_color.a = 1.0
	_target_flame_color = Color.from_hsv(
		phase.light_color.h,
		maxf(phase.light_color.s, 0.55),
		phase.light_color.v,
		phase.light_color.a
	)


func blend_mood(weight: float) -> void:
	_light.light_color = _start_light_color.lerp(_target_light_color, weight)
	_flame.modulate = _start_flame_color.lerp(_target_flame_color, weight)
