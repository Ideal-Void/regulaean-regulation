extends Node

var speed = Game.difficulty_modifier * 20 + 200
var spacing = 64
var slowdown_threshold : float = Game.difficulty_modifier + 4.0
var speedup = 0.0
@onready var marble : PackedScene = preload("res://scenes/marble.tscn")
@onready var pusher : PackedScene = preload("res://scenes/pusher.tscn")

func get_adjacent_marble_color(marb : PathFollow2D, side : String):
	var fb = 0
	if side == "fwd":
		fb = 1
	elif side == "bck":
		fb = -1
	var idx = marb.get_child(0).chain_index-fb
	if idx >= Game.chain.size() or idx < 0:
		return "unset"
	else:
		return Game.chain[idx].get_child(0).color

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
		Game.chain.append(newmarb)
	var push = pusher.instantiate()
	var pushy = tether_marble(push, Game.chain.size())
	pushy.add_child(push)
	Game.chain.append(pushy)

func _physics_process(delta: float) -> void:
	if Game.chain.is_empty():
		return
	# lose if reaching the exit
	if Game.chain[0].progress_ratio == 1.0 and not Game.loss:
		Game.level_end.emit("loss")
	# win if all that's left is the pusher bug
	if Game.chain[0].get_child(0).color == "pusher" and not Game.loss:
		Game.level_end.emit("win")
		Game.chain[0].queue_free()
		Game.chain.pop_at(0)
	if Game.loss:
		speedup += 0.01
		Game.chain[0].progress += (speed * delta) * (slowdown_threshold * speedup)
		_sync_chain()
		if Game.chain[0].progress_ratio == 1.0:
			Game.chain.pop_front().queue_free()
	elif not Game.win:
		var ratio_from_end: float = 1.0 - Game.chain[0].progress_ratio
		if Game.chain[0].progress_ratio > (slowdown_threshold - 1.0) / slowdown_threshold:
			Game.chain[0].progress += (speed * delta) * (ratio_from_end * slowdown_threshold) + 0.1
		else:
			Game.chain[0].progress += (speed * delta)
		_sync_chain()

# keep them all nicely stuck together
func _sync_chain() -> void:
	var lead_progress = Game.chain[0].progress
	for marb in range(1, Game.chain.size()):
		Game.chain[marb].progress = lead_progress - spacing * marb

func _on_entering_chain(roller: Marble, flyer: Marble, side: String):
	var newmarb = tether_marble(flyer, roller.chain_index)
	await get_tree().process_frame
	flyer.reparent(newmarb)
	# ^^^ i tried to put the reparent in the tether_marble() function
	# to run if it detects an index of -1, which is default for just-launched marbles
	# but no matter what arrangement of awaits i tried, it always came back a null instance
	flyer.global_transform = newmarb.global_transform
	var insert_index = roller.chain_index
	# reindex all marbles
	for i in range(Game.chain.size()):
		Game.chain[i].get_child(0).chain_index = i
	if side == "front": # the chain will bump forward if collision is detected on the front half of the marble
		Game.chain.insert(insert_index+1, newmarb)
		newmarb.progress = Game.chain[insert_index+1].progress
	else: # conversely, it will bump forward if collision is detected on the back
		Game.chain.insert(insert_index, newmarb)
		newmarb.progress = Game.chain[insert_index+1].progress + 64
		for marb in range(insert_index):
			Game.chain[marb].progress += spacing
	# determine which hitsound to play
	var front = detect_color_match(newmarb, "fwd")
	var back = detect_color_match(newmarb, "bck")
	if front or back:
		flyer.snd_hit_good.play()
		# match-3 logic!
		var matching : Array = []
		var matchingfront : Array[int] = []
		var matchingback : Array[int] = []
		var checknext : PathFollow2D = newmarb
		# reindex all marbles
		for i in range(Game.chain.size()):
			Game.chain[i].get_child(0).chain_index = i
		while checknext.get_child(0).color == flyer.color:
			if checknext.get_child(0).chain_index+1 < Game.chain.size():
				matchingback.append(checknext.get_child(0).chain_index)
				checknext = Game.chain[checknext.get_child(0).chain_index+1]
			else:
				break
		checknext = newmarb
		while checknext.get_child(0).color == flyer.color:
			if checknext.get_child(0).chain_index+1 > 0 and Game.chain.size()-1 not in matchingfront:
				matchingfront.append(checknext.get_child(0).chain_index)
				checknext = Game.chain[checknext.get_child(0).chain_index-1]
			else:
				break
		matchingback.pop_front()
		matchingfront.reverse()
		if matchingfront.size() > 1 and matchingfront[0] > matchingfront[1]:
			matchingfront.pop_front()
		matching = matchingfront + matchingback
		if matching.size() >= 3:
			# remove all matched marbles
			var remover = matching[0]
			for i in matching:
				Game.chain[remover].queue_free()
				Game.chain.pop_at(remover)
			if matching.size() >= 5:
				Game.chain[-1].get_child(0).snd_match_lrg.play()
			elif matching.size() >= 4:
				Game.chain[-1].get_child(0).snd_match_med.play()
			else:
				Game.chain[-1].get_child(0).snd_match_sml.play()
		# reindex all marbles
		for i in range(Game.chain.size()):
			Game.chain[i].get_child(0).chain_index = i
	else:
		flyer.snd_hit_bad.play()
	flyer.finished.emit()

func _on_level_end(type : String):
	if type == "loss":
		Game.loss = true
	if type == "win":
		Game.win = true
