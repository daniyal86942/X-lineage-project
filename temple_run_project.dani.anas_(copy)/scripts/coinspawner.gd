
extends Node3D

@export var coin_scene: PackedScene
@export var platform_spawner: Node3D
@export var obstacle_spawner: Node3D

# COIN SETTINGS
@export var platform_length: float = 4.2
@export var coin_height: float = 2.5
@export var coin_spacing: float = 0.18
@export var coin_scale: float = 0.3

# SIDE POSITION
@export var side_offset: float = 1.0

# COIN MODEL ROTATION
@export var coin_rotation_x: float = 90.0
@export var coin_rotation_y: float = 0.0
@export var coin_rotation_z: float = 0.0

var coin_count_options: Array[int] = [2, 3]
var used_platforms: Array[Node3D] = []

const CORNER_GROUP: String = "corner_platform"

var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	process_priority = 10
	print("COIN SPAWNER STARTED")


func _process(_delta: float) -> void:
	if coin_scene == null:
		return

	if not is_instance_valid(platform_spawner):
		return

	if not is_instance_valid(obstacle_spawner):
		return

	var platforms: Array = platform_spawner.get_platforms()

	# Clean up removed platforms.
	for i in range(used_platforms.size() - 1, -1, -1):
		if not is_instance_valid(used_platforms[i]):
			used_platforms.remove_at(i)

	for platform in platforms:
		if not is_instance_valid(platform):
			continue

		if used_platforms.has(platform):
			continue

		if platform.is_in_group(CORNER_GROUP):
			continue

		if not obstacle_spawner.is_platform_processed(platform):
			continue

		if obstacle_spawner.has_obstacle_on_platform(platform):
			used_platforms.append(platform)
			continue

		spawn_coin_line(platform)
		used_platforms.append(platform)


func spawn_coin_line(platform: Node3D) -> void:

	var coin_count: int = coin_count_options[
		rng.randi_range(0, coin_count_options.size() - 1)
	]

	# Platform length follows local X.
	var forward: Vector3 = (
		platform.global_transform.basis.x
	).normalized()

	# Platform width follows local Z.
	var right: Vector3 = (
		platform.global_transform.basis.z
	).normalized()

	# Randomly choose left, middle, or right.
	var lane_options: Array[float] = [
		-side_offset,
		0.0,
		side_offset
	]

	var selected_lane: float = lane_options[
		rng.randi_range(0, lane_options.size() - 1)
	]

	# Center the coin line.
	var start_offset: float = -(
		float(coin_count - 1) * coin_spacing
	) / 2.0

	for i in range(coin_count):

		var forward_offset: float = (
			start_offset + float(i) * coin_spacing
		)

		var coin := coin_scene.instantiate() as Node3D

		if coin == null:
			push_error("Coin scene root must be Node3D.")
			continue

		platform.add_child(coin)

		# Position coins in one straight line.
		coin.global_position = (
			platform.global_position
			+ forward * forward_offset
			+ right * selected_lane
			+ Vector3.UP * coin_height
		)

		coin.scale = Vector3.ONE * coin_scale

		# Same starting orientation for every coin.
		coin.global_rotation = platform.global_rotation

		coin.rotate_object_local(
			Vector3.RIGHT,
			deg_to_rad(coin_rotation_x)
		)

		coin.rotate_object_local(
			Vector3.UP,
			deg_to_rad(coin_rotation_y)
		)

		coin.rotate_object_local(
			Vector3.BACK,
			deg_to_rad(coin_rotation_z)
		)

	print(
		"COINS: ", coin_count,
		" | SIDE: ", selected_lane
	)
