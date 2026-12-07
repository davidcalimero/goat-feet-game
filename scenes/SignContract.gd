extends Panel

@onready var sign_contract = $"AcceptContract"

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	sign_contract.pressed.connect(_sign)
	
func _sign() -> void:
	visible = false
