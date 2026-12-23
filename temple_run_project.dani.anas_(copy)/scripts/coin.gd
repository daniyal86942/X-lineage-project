extends Area3D

@export var rotation_speed: float = 120.0


func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	rotate_y(deg_to_rad(rotation_speed) * delta)


func _on_body_entered(body: Node3D) -> void:
	if body is CharacterBody3D:
		var counter = get_tree().get_first_node_in_group("coin_counter")

		if counter != null:
			counter.add_coin()

		queue_free()
