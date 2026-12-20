extends CanvasLayer

@export var player: CharacterBody3D

@onready var distancelabel: Label = $distancelabel
@onready var scorelabel: Label = $scorelabel


var distance_travelled: float = 0.0
var score: int = 0


func _ready() -> void:
	distancelabel.position = Vector2(20, 20)
	scorelabel.position = Vector2(20, 55)

	distancelabel.add_theme_font_size_override("font_size", 24)
	scorelabel.add_theme_font_size_override("font_size", 24)

	distancelabel.text = "Distance: 0 m"
	scorelabel.text = "Score: 0"

	if not is_instance_valid(player):
		push_warning("Assign Player in the HUD Inspector.")


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return

	# Measure the distance the player moves across the ground.
	var horizontal_speed = Vector2(
		player.velocity.x,
		player.velocity.z
	).length()

	distance_travelled += horizontal_speed * delta

	# Score increases by 10 points per metre travelled.
	score = int(distance_travelled * 10.0)

	distancelabel.text = (
		"Distance: %d m" % int(distance_travelled)
	)

	scorelabel.text = "Score: %d" % score
