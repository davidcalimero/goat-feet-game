class_name PhysicsDie
extends RigidBody3D

const FACE_NAMES: Array[String] = ["sun", "moon", "chalice", "dagger", "tree_with_rope", "eye"]

@onready var impact_audio: DieImpactAudio = $ImpactAudio
@onready var body: MeshInstance3D = $Body

var _body_material: StandardMaterial3D
var _life_loss_tween: Tween


func _ready() -> void:
	_body_material = body.material_override.duplicate() as StandardMaterial3D
	body.material_override = _body_material


func top_face_name() -> String:
	var face_axes: Array[Vector3] = [
		global_basis.y,
		global_basis.x,
		global_basis.z,
		-global_basis.y,
		-global_basis.z,
		-global_basis.x,
	]
	var top_face_index: int = 0
	for index: int in range(1, face_axes.size()):
		if face_axes[index].dot(Vector3.UP) > face_axes[top_face_index].dot(Vector3.UP):
			top_face_index = index
	return FACE_NAMES[top_face_index]


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	impact_audio.process_contacts(state)


func throw(start: Transform3D, velocity: Vector3, spin: Vector3) -> void:
	global_transform = start
	linear_velocity = velocity
	angular_velocity = spin
	sleeping = false


func flash_life_loss() -> void:
	if _life_loss_tween and _life_loss_tween.is_running():
		_life_loss_tween.kill()
	_body_material.albedo_color = Color.WHITE
	_life_loss_tween = create_tween()
	_life_loss_tween.tween_property(_body_material, "albedo_color", Color(1.0, 0.18, 0.14), 0.08)
	_life_loss_tween.tween_property(_body_material, "albedo_color", Color.WHITE, 0.32)
