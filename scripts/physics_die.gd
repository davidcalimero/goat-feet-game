class_name PhysicsDie
extends RigidBody3D

const FACE_NAMES: Array[String] = ["sun", "moon", "chalice", "dagger", "tree_with_rope", "eye"]

@onready var impact_audio: DieImpactAudio = $ImpactAudio
@onready var feedback_animation: AnimationPlayer = $FeedbackAnimation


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
	feedback_animation.play(&"RESET")
	feedback_animation.advance(0.0)
	feedback_animation.stop()
	global_transform = start
	linear_velocity = velocity
	angular_velocity = spin
	sleeping = false


func burn() -> void:
	feedback_animation.play(&"burn")
	feedback_animation.advance(0.0)


func flash_life_loss() -> void:
	feedback_animation.stop()
	feedback_animation.play(&"life_lost")


func flash_collection() -> void:
	feedback_animation.stop()
	feedback_animation.play(&"collected")
