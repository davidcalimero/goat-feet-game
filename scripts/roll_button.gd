extends Button

@onready var dice_table =  get_parent().get_parent()

func _ready():
	self.pressed.connect(_button_pressed)

func _button_pressed():
	dice_table.roll_dice()
