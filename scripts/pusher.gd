@icon ("res://addons/at-icons/node2d/football.svg")
extends Marble

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	color = "pusher"
	state = "pushing"

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
