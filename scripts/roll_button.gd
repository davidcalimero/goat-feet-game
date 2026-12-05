extends Button

@onready var dice_table =  get_parent().get_parent()

func _ready():
	self.pressed.connect(_button_pressed)
	
func _process(delta: float) -> void:
	if dice_table != null :
		self.visible = !dice_table.is_rolling

func _button_pressed():
	dice_table.roll_dice()
