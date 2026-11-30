extends Node

var speed = Game.difficulty_modifier * 20 + 200
var spacing = 64
var slowdown_threshold : float = Game.difficulty_modifier + 4.0
var speedup = 0.0
@onready var marble : PackedScene = preload("res://scenes/marble.tscn")
@onready var chain : Array[PathFollow2D] = []

func get_adjacent_marble_color(marb : PathFollow2D, side : String):
	var fb
	if side == "fwd":
		fb = 1
	elif side == "bck":
		fb = -1
	else:
		fb = 0
	return chain[marb.get_child(0).chain_index-fb].get_child(0).color

func detect_color_match(marb : PathFollow2D, side : String):
	if get_adjacent_marble_color(marb, side) == marb.get_child(0).color:
		return true
	else:
		return false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Game.level_end.connect(_on_level_end)
	Game.marble_entering_chain.connect(_on_entering_chain)
	for i in range(randi_range(Game.difficulty_modifier*10+20,Game.difficulty_modifier*10+30)):
		var newmarb := PathFollow2D.new()
		var minimarb := marble.instantiate()
		newmarb.loop = false
		minimarb.state = "rolling"
		minimarb.chain_index = i
		newmarb.add_child(minimarb)
		add_child(newmarb)
		chain.append(newmarb)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	if chain.is_empty():
		return
	if chain[0].progress_ratio == 1.0 and not Game.loss:
		Game.level_end.emit("loss")
	if Game.loss:
		speedup += 0.01
		chain[0].progress += (speed * delta) * (slowdown_threshold * speedup)
		_sync_chain()
		if chain[0].progress_ratio == 1.0:
			chain.pop_front().queue_free()
	else:
		var ratio_from_end: float = 1.0 - chain[0].progress_ratio
		if chain[0].progress_ratio > (slowdown_threshold - 1.0) / slowdown_threshold:
			chain[0].progress += (speed * delta) * (ratio_from_end * slowdown_threshold) + 0.1
		else:
			chain[0].progress += (speed * delta)
		_sync_chain()

func _sync_chain() -> void:
	var lead_progress := chain[0].progress
	for marb in range(1, chain.size()):
		chain[marb].progress = lead_progress - spacing * marb

func _on_entering_chain(roller: Marble, flyer: Marble, side: String):
	flyer.state = "rolling"
	var newmarb := PathFollow2D.new()
	newmarb.loop = false
	await get_tree().process_frame
	flyer.reparent(newmarb)
	add_child(newmarb)
	flyer.global_position = newmarb.global_position
	flyer.global_rotation = newmarb.global_rotation
	var insert_index = roller.chain_index
	if side == "back": # the chain will bump forward if collision is detected on front half of marble
		chain.insert(insert_index+1, newmarb)
		newmarb.progress = chain[insert_index+1].progress
	else:
		chain.insert(insert_index, newmarb)
		newmarb.progress = chain[insert_index+1].progress + 64
		for i in range(insert_index):
			chain[i].progress += spacing
	for i in range(chain.size()):
		chain[i].get_child(0).chain_index = i
	if flyer.chain_index == 0 and detect_color_match(newmarb, "bck"):
		flyer.snd_hit_good.play()
	elif flyer.chain_index == chain.size() and detect_color_match(newmarb, "fwd"):
		flyer.snd_hit_good.play()
	if detect_color_match(newmarb, "fwd") or detect_color_match(newmarb, "bck"):
		flyer.snd_hit_good.play()
	else:
		flyer.snd_hit_bad.play()
	flyer.finished.emit()

func _on_level_end(type : String):
	if type == "loss":
		Game.loss = true
