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

func tether_marble(marb : Marble, idx : int) -> PathFollow2D:
	var newmarb := PathFollow2D.new()
	newmarb.loop = false
	marb.state = "rolling"
	marb.chain_index = idx
	add_child(newmarb)
	return newmarb

func _ready() -> void:
	Game.level_end.connect(_on_level_end)
	Game.marble_entering_chain.connect(_on_entering_chain)
	# geenrate random chain of marbles with length dependent on difficulty
	for i in range(randi_range(Game.difficulty_modifier*10+20,Game.difficulty_modifier*10+30)):
		var marb = marble.instantiate()
		var newmarb = tether_marble(marb, i)
		newmarb.add_child(marb)
		chain.append(newmarb)

func _physics_process(delta: float) -> void:
	if chain.is_empty():
		return
	# lose if reaching the exit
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

# keep them all nicely stuck together
func _sync_chain() -> void:
	var lead_progress := chain[0].progress
	for marb in range(1, chain.size()):
		chain[marb].progress = lead_progress - spacing * marb

func _on_entering_chain(roller: Marble, flyer: Marble, side: String):
	var newmarb = tether_marble(flyer, roller.chain_index)
	await get_tree().process_frame
	flyer.reparent(newmarb)
	# ^^^ i tried to put the reparent in the tether_marble() function
	# to run if it detects an index of -1, which is default for just-launched marbles
	# but no matter what arrangement of awaits i tried, it always came back a null instance
	flyer.global_transform = newmarb.global_transform
	var insert_index = roller.chain_index
	if side == "back": # the chain will bump backward if collision is detected on the back half of the marble
		chain.insert(insert_index+1, newmarb)
		newmarb.progress = chain[insert_index+1].progress
	else: # conversely, it will bump forward if collision is detected on front
		chain.insert(insert_index, newmarb)
		newmarb.progress = chain[insert_index+1].progress + 64
		for marb in range(insert_index):
			chain[marb].progress += spacing
	# reindex all marbles
	for i in range(chain.size()):
		chain[i].get_child(0).chain_index = i
	# determine which hitsound to play
	# i wish it were more convenient to check all these elifs in a single if
	# without running into an error because of the indedx being out of bounds
	# but if there is, i haven't found it yet
	if flyer.chain_index == 0 and detect_color_match(newmarb, "bck"):
		flyer.snd_hit_good.play()
	elif flyer.chain_index == chain.size() and detect_color_match(newmarb, "fwd"):
		flyer.snd_hit_good.play()
	elif detect_color_match(newmarb, "fwd") or detect_color_match(newmarb, "bck"):
		flyer.snd_hit_good.play()
	else:
		flyer.snd_hit_bad.play()
	flyer.finished.emit()

func _on_level_end(type : String):
	if type == "loss":
		Game.loss = true
	if type == "win":
		Game.win = true
