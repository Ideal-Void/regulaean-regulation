extends Node2D

var controller_active : bool = false
var loss = false
var win = false
var STICK_DEADZONE : float = 0.2
var direction : Vector2
var level_difficulty : int = 0
var player_difficulty : int = 0
var difficulty_modifier : int = level_difficulty + player_difficulty
var chain : Array[PathFollow2D] = []
signal level_begin
signal level_end
signal marble_entering_chain

# Called when the node enters the scene tree for the first time.
func _ready():
	pass

func _input(event: InputEvent) -> void:
	# detects if a controller was just used
	if (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and abs(event.axis_value) > STICK_DEADZONE):
		controller_active = true
	elif (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed):
		controller_active = false

	# disabled kbm input while controller is active (e.g. blocks mouse cursor from aiming while spinning joystick)
	if controller_active and event is InputEventKey:
		get_viewport().set_input_as_handled()
