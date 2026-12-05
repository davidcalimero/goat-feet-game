class_name PhaseConfig
extends Resource

## One phase of the run: collect `required_count` of `symbol` within `max_rolls` rolls.

@export_enum("sun", "moon", "chalice", "dagger", "tree_with_rope", "eye") var symbol: String = "sun"
@export_range(1, 25) var required_count: int = 3
@export_range(1, 20) var max_rolls: int = 5

@export_group("Mood")
@export var light_color: Color = Color(1, 0.85, 0.7)
@export_range(0.0, 4.0) var light_energy: float = 1.5
@export var ambient_color: Color = Color(0.7, 0.55, 0.5)
@export_range(0.0, 2.0) var ambient_energy: float = 0.5
## Tint applied to the 2D background, lady and table art.
@export var background_tint: Color = Color.WHITE
