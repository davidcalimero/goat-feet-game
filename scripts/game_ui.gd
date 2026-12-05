extends Control

@onready var roll_button = $RollButton
@onready var dice_table =  get_parent()
@onready var displayResults = $DisplayResults

@export var display_symbols : Array[TextureRect] 
@export var image_symbols : Array[Texture2D]
@export var meaning_symbols : Array[String]

var waiting_results = false

func _ready():
	roll_button.pressed.connect(_button_pressed)


func _button_pressed():
	dice_table.roll_dice()
	
	
func _on_dice_table_roll_finished(results: PackedStringArray) -> void:
	var list = dice_table.results
	print("-----------------")
	for i : int in range (0, 5):
		for x : int in range(0, 6) :
			if meaning_symbols[x] == list[i] :
				#print(meaning_symbols[x], " ", list[i])
				display_symbols[i].texture = image_symbols[x]
				#print(display_symbols[i].texture.resource_name)
				break
	displayResults.visible = true
	roll_button.visible = true


func _on_dice_table_roll_started() -> void:
	waiting_results = true
	roll_button.visible = false
	displayResults.visible = false
