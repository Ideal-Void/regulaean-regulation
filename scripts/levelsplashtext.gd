extends Label

@onready var snd_pusher_pop = $bugpop
var playing = true

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if Game.win:
		visible = true
		text = "YOU WIN"
		if playing:
			snd_pusher_pop.play()
			playing = false
	elif Game.loss:
		visible = true
		text = "YOU LOSE"
	else:
		visible = false
