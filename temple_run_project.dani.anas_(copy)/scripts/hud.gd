extends CanvasLayer

@export var player: CharacterBody3D
@export var coinlabel: Label

@onready var distancelabel: Label = $distancelabel
@onready var scorelabel: Label = $scorelabel


var distance_travelled: float = 0.0
var score: int = 0
var coins: int = 0


func _ready() -> void:
	add_to_group("coin_counter")

	distancelabel.position = Vector2(20, 20)
	scorelabel.position = Vector2(20, 55)
	coinlabel.position = Vector2(20, 90)

	distancelabel.add_theme_font_size_override("font_size", 24)
	scorelabel.add_theme_font_size_override("font_size", 24)
	coinlabel.add_theme_font_size_override("font_size", 24)

	distancelabel.text = "Distance: 0 m"
	scorelabel.text = "Score: 0"
	coinlabel.text = "Coins: 0"

	if not is_instance_valid(player):
		push_warning("Assign Player in the HUD Inspector.")


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return

	var horizontal_speed = Vector2(
		player.velocity.x,
		player.velocity.z
	).length()

	distance_travelled += horizontal_speed * delta
	score = int(distance_travelled * 10.0)

	distancelabel.text = "Distance: %d m" % int(distance_travelled)
	scorelabel.text = "Score: %d" % score


func add_coin() -> void:
	coins += 1
	coinlabel.text = "Coins: %d" % coins
