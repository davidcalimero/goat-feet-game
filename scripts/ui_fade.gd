extends AnimationPlayer

## Emitted as soon as set_shown starts a fade, before the fade-out finishes and hides the target.
signal shown_changed(shown: bool)

@onready var target: Control = get_parent()

var _shown: bool


func _ready() -> void:
	_shown = target.visible
	if not _shown:
		target.modulate.a = 0.0
	animation_finished.connect(_on_animation_finished)


func is_shown() -> bool:
	return _shown


func set_shown(show_target: bool) -> void:
	if _shown == show_target:
		return
	_shown = show_target
	var fade_position: float = current_animation_position if assigned_animation == &"fade" else (
		get_animation(&"fade").length if target.visible else 0.0)
	target.show()
	if target is BaseButton:
		target.disabled = not show_target
	play(&"fade", -1, 1.0 if show_target else -1.0, not show_target)
	seek(fade_position, true)
	advance(0)
	shown_changed.emit(show_target)


func _on_animation_finished(_animation: StringName) -> void:
	if not _shown:
		target.hide()
