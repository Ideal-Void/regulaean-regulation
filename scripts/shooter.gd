@icon ("res://addons/at-icons/node2d/flintlock.svg")
extends Node2D

var marble : PackedScene = preload("res://scenes/marble.tscn")
var speedshot = false
var can_shoot = true
@onready var snd_shoot = $shoot
@onready var snd_swap = $swap
@onready var snd_reload = $reload
@onready var loaded = $marble
@onready var backup = $backup

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Game.level_end.connect(_on_level_end)
	loaded.state = "loaded"
	backup.state = "backup"

func shoot():
	if can_shoot:
		can_shoot = false
		loaded.visible = false # fakes the appearance of shooting the marble by hiding the one in the launcher and spawning a new one
		var marb = marble.instantiate()
		marb.color = loaded.color
		marb.state = "flying"
		if speedshot:
			marb.set_speed(1500)
		marb.finished.connect(reload)
		owner.add_child(marb)
		snd_shoot.play()
		marb.transform = loaded.global_transform

func swap():
	var tmpcolor = loaded.color
	loaded.set_color(backup.color)
	backup.set_color(tmpcolor)
	snd_swap.play()

func reload():
	var colors_in_chain : Array[String]
	for m in Game.chain:
		var mcolor = m.get_child(0).color
		if mcolor not in colors_in_chain and mcolor != "pusher":
			colors_in_chain.append(m.get_child(0).color)
	if colors_in_chain.size() > 0:
		if backup.color not in colors_in_chain:
			backup.set_color(colors_in_chain[randi_range(0,colors_in_chain.size()-1)])
		loaded.set_color(backup.color)
		backup.set_color(colors_in_chain[randi_range(0,colors_in_chain.size()-1)])
	loaded.visible = true
	snd_reload.play()
	can_shoot = true

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if Game.controller_active:
		# get vector from joystick angle
		Game.direction = Input.get_vector("player_left", "player_right", "player_up", "player_down")
	else:
		# get vector from the angle between the shooter's centerpoint and  the mouse
		Game.direction = get_global_mouse_position() - global_position
	# calculate angle and apply rotation around the center
	global_rotation = Game.direction.angle()
	if Input.is_action_just_pressed("player_shoot"):
		shoot()
	if Input.is_action_just_pressed("player_swap"):
		swap()

func _on_level_end(type):
	# i might do something different eventually
	if type == "loss":
		can_shoot = false
		loaded.visible = false
		backup.visible = false
	if type == "win":
		can_shoot = false
		loaded.visible = false
		backup.visible = false
