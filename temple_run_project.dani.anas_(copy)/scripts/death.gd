
extends Area3D

@export var restart_delay: float = 1.5

@onready var timer: Timer = $Timer

var player_died: bool = false
var death_label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	monitoring = true

	timer.one_shot = true
	timer.wait_time = restart_delay
	timer.process_mode = Node.PROCESS_MODE_ALWAYS

	if not timer.timeout.is_connected(_on_timer_timeout):
		timer.timeout.connect(_on_timer_timeout)


func _physics_process(_delta: float) -> void:
	if player_died:
		return

	# Check every player currently inside the death area.
	for body in get_overlapping_bodies():

		# Ignore anything that isn't the player.
		if not body is CharacterBody3D:
			continue

		# Allow the player to crouch underneath.
		if body.get("is_crouching") == true:
			continue

		# The player is standing or jumping into the obstacle.
		player_died = true
		show_death_screen()
		return


func show_death_screen() -> void:
	# Create the death screen.
	var canvas := CanvasLayer.new()
	canvas.name = "DeathCanvas"
	canvas.process_mode = Node.PROCESS_MODE_ALWAYS

	death_label = Label.new()
	death_label.text = "YOU DIED"
	death_label.add_theme_font_size_override("font_size", 64)
	death_label.add_theme_color_override("font_color", Color.RED)

	death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	death_label.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	canvas.add_child(death_label)
	get_tree().current_scene.add_child(canvas)

	# Pause the game and start the timer.
	get_tree().paused = true
	timer.start()


func _on_timer_timeout() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
