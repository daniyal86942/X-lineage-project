extends Node

@onready var music1: AudioStreamPlayer = $Music1
@onready var music2: AudioStreamPlayer = $Music2
@onready var music3: AudioStreamPlayer = $Music3

var hud: CanvasLayer
var current_music: int = 0


func _ready() -> void:
	# Wait one frame so the HUD has joined its group.
	await get_tree().process_frame
	hud = get_tree().get_first_node_in_group("game_hud") as CanvasLayer

	if hud == null:
		push_error("HUD not found! Check the game_hud group.")
		return

	change_music(1)


func _process(_delta: float) -> void:
	if not is_instance_valid(hud):
		return

	var distance: float = hud.distance_travelled

	if distance < 1000:
		change_music(1)
	elif distance < 2000:
		change_music(2)
	else:
		change_music(3)


func change_music(music_number: int) -> void:
	if current_music == music_number:
		return

	music1.stop()
	music2.stop()
	music3.stop()
	current_music = music_number

	match music_number:
		1:
			music1.play()
		2:
			music2.play()
		3:
			music3.play()
