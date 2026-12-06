class_name DieImpactAudio
extends Node

## Sounds per surface; use an AudioStreamRandomizer for variants and random pitch/volume.
@export var dice_impact_stream: AudioStream
@export var table_impact_stream: AudioStream
## Impact speed change (m/s) below which a contact is silent, and at which it is loudest.
## Loudness is proportional to impact speed, like a real hit.
@export var silent_impact_speed: float = 0.4
@export var loudest_impact_speed: float = 6.0
## Shortest gap between two sounds of the same kind from this die.
@export var impact_cooldown: float = 0.06

var _last_dice_impact_ms: int = -1000
var _last_table_impact_ms: int = -1000
## Each player's volume_db from the scene, used as its loudest level.
var _dice_base_db: float
var _table_base_db: float

@onready var dice_impact_player: AudioStreamPlayer3D = $DiceImpactSound
@onready var table_impact_player: AudioStreamPlayer3D = $TableImpactSound


func _ready() -> void:
	dice_impact_player.stream = dice_impact_stream
	table_impact_player.stream = table_impact_stream
	_dice_base_db = dice_impact_player.volume_db
	_table_base_db = table_impact_player.volume_db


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
	_last_dice_impact_ms = _play_impact(dice_impact_player, _dice_base_db, dice_impact_speed, _last_dice_impact_ms)
	_last_table_impact_ms = _play_impact(table_impact_player, _table_base_db, table_impact_speed, _last_table_impact_ms)


func _play_impact(player: AudioStreamPlayer3D, base_db: float, impact_speed: float, last_impact_ms: int) -> int:
	var now_ms: int = Time.get_ticks_msec()
	if player.stream == null or impact_speed < silent_impact_speed:
		return last_impact_ms
	if now_ms - last_impact_ms < impact_cooldown * 1000.0:
		return last_impact_ms
	player.volume_db = base_db + linear_to_db(minf(impact_speed / loudest_impact_speed, 1.0))
	player.play()
	return now_ms
