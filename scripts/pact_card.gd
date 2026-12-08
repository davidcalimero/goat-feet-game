class_name PactCard
extends Button

## One pact entry in the grimoire.

@export var active_style: StyleBox

@onready var title_label: Label = $Margin/Content/Title
@onready var lore_label: Label = $Margin/Content/Lore
@onready var blessing_label: RichTextLabel = $Margin/Content/Blessing
@onready var curse_label: RichTextLabel = $Margin/Content/Curse


func show_pact(pact: PactConfig, active: bool) -> void:
	title_label.text = pact.title + ("  (active)" if active else "")
	blessing_label.text = "\n".join(pact.blessings())
	curse_label.text = "\n".join(pact.curses())
	lore_label.text = pact.lore
	lore_label.visible = not pact.lore.is_empty()
	if active:
		add_theme_stylebox_override("normal", active_style)
		add_theme_stylebox_override("hover", active_style)
