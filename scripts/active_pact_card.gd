class_name ActivePactCard
extends PanelContainer

@onready var title_label: Label = $Margin/Content/Title
@onready var blessing_label: RichTextLabel = $Margin/Content/Blessing
@onready var curse_label: RichTextLabel = $Margin/Content/Curse
@onready var glow: Node2D = $BorderHighlight
@onready var feedback: AnimationPlayer = $Feedback

var _pending_effects: int = PactConfig.Effect.NONE
var _playing_effects: int = PactConfig.Effect.NONE
var _highlight_style: StyleBoxFlat


func _ready() -> void:
	_highlight_style = get_theme_stylebox(&"panel").duplicate() as StyleBoxFlat
	_highlight_style.draw_center = false
	_highlight_style.shadow_size = 0
	glow.draw.connect(_draw_highlight)
	resized.connect(glow.queue_redraw)
	glow.queue_redraw()


func _draw_highlight() -> void:
	glow.material.set_shader_parameter("card_width", maxf(size.x, 1.0))
	glow.draw_style_box(_highlight_style, Rect2(Vector2.ZERO, size))


func show_pact(pact: PactConfig) -> void:
	title_label.text = pact.title
	blessing_label.text = "\n".join(pact.blessings()).replace("[img=24x24]", "[img=13x13]")
	curse_label.text = "\n".join(pact.curses()).replace("[img=24x24]", "[img=13x13]")


func trigger(effects: int) -> void:
	_pending_effects |= effects
	if is_visible_in_tree() and _pending_effects != PactConfig.Effect.NONE:
		_play_feedback()


func reset_feedback() -> void:
	_pending_effects = PactConfig.Effect.NONE
	_playing_effects = PactConfig.Effect.NONE
	feedback.stop()
	glow.material.set_shader_parameter("intensity", 0.0)


func _on_visibility_changed() -> void:
	if not is_node_ready():
		return
	if not is_visible_in_tree():
		# Hidden mid-pulse (e.g. the grimoire opened): replay it once shown again.
		if feedback.is_playing():
			_pending_effects |= _playing_effects
			feedback.stop()
			glow.material.set_shader_parameter("intensity", 0.0)
	elif _pending_effects != PactConfig.Effect.NONE:
		_play_feedback()


func _play_feedback() -> void:
	var blessing: bool = (_pending_effects & PactConfig.Effect.BLESSING) != 0
	var curse: bool = (_pending_effects & PactConfig.Effect.CURSE) != 0
	glow.material.set_shader_parameter("blessing", blessing)
	glow.material.set_shader_parameter("curse", curse)
	feedback.stop()
	feedback.play(&"trigger")
	feedback.advance(0)
	_playing_effects = _pending_effects
	_pending_effects = PactConfig.Effect.NONE
