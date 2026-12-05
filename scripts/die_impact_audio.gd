class_name DieImpactAudio
extends Node

## One recording per surface; each hit varies its volume and pitch by impact strength.
@export var dice_impact_stream: AudioStream
@export var table_impact_stream: AudioStream
## Impact speed change (m/s) below which a contact is silent, and at which it is loudest.
@export var silent_impact_speed: float = 0.4
@export var loudest_impact_speed: float = 6.0
@export var quietest_volume_db: float = -24.0
## Pitch at the softest and the hardest hit, before random variation.
@export var soft_hit_pitch: float = 0.9
@export var hard_hit_pitch: float = 1.1
@export var random_pitch_variation: float = 0.06
@export var random_volume_variation_db: float = 2.0
## Shortest gap between two sounds of the same kind from this die.
@export var impact_cooldown: float = 0.06

var _last_dice_impact_ms: int = -1000
var _last_table_impact_ms: int = -1000

@onready var dice_impact_player: AudioStreamPlayer3D = $DiceImpactSound
@onready var table_impact_player: AudioStreamPlayer3D = $TableImpactSound


func _ready() -> void:
	dice_impact_player.stream = dice_impact_stream
	table_impact_player.stream = table_impact_stream


func process_contacts(state: PhysicsDirectBodyState3D) -> void:
	var dice_impact_speed: float = 0.0
	var table_impact_speed: float = 0.0
	for index: int in range(state.get_contact_count()):
		var other: Object = state.get_contact_collider_object(index)
		var impact_speed: float = state.get_contact_impulse(index).length() * state.inverse_mass
		if other is PhysicsDie:
			# Both dice see the contact; only one of them plays it.
			if get_parent().get_instance_id() < other.get_instance_id():
				dice_impact_speed = maxf(dice_impact_speed, impact_speed)
		elif other is Node and (other as Node).is_in_group(&"dice_table_surface"):
			table_impact_speed = maxf(table_impact_speed, impact_speed)
	_last_dice_impact_ms = _play_impact(dice_impact_player, dice_impact_speed, _last_dice_impact_ms)
	_last_table_impact_ms = _play_impact(table_impact_player, table_impact_speed, _last_table_impact_ms)


func _play_impact(player: AudioStreamPlayer3D, impact_speed: float, last_impact_ms: int) -> int:
	var now_ms: int = Time.get_ticks_msec()
	if player.stream == null or impact_speed < silent_impact_speed:
		return last_impact_ms
	if now_ms - last_impact_ms < impact_cooldown * 1000.0:
		return last_impact_ms
	var strength: float = inverse_lerp(silent_impact_speed, loudest_impact_speed, impact_speed)
	strength = clampf(strength, 0.0, 1.0)
	player.volume_db = lerpf(quietest_volume_db, 0.0, strength) \
			+ randf_range(-random_volume_variation_db, random_volume_variation_db)
	player.pitch_scale = lerpf(soft_hit_pitch, hard_hit_pitch, strength) \
			* (1.0 + randf_range(-random_pitch_variation, random_pitch_variation))
	player.play()
	return now_ms
