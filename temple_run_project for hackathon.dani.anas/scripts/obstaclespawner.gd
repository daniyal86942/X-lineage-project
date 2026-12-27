extends Node3D

@export var normal_obstacle_scene: PackedScene
@export var crouch_obstacle_scene: PackedScene
@export var player: CharacterBody3D
@export var platform_spawner: Node3D

# NORMAL OBSTACLE SETTINGS
@export var normal_obstacle_height: float = 2.1
@export var normal_obstacle_rotation_offset: float = 90.0

# CROUCH OBSTACLE SETTINGS
@export var crouch_obstacle_height: float = 0.0
@export var crouch_obstacle_rotation_offset: float = 180.0
@export var crouch_obstacle_right_offset: float = 2.0
@export var crouch_obstacle_end_offset: float = 0.0

# PLATFORM DIMENSIONS
@export var platform_length: float = 4.0

const MIN_PLATFORM_DISTANCE: int = 5
const OBSTACLE_CHANCE: float = 0.5
const CORNER_GROUP: String = "corner_platform"

var spawned_platforms: Array = []
var obstacle_for_platform: Dictionary = {}
var must_leave_gap: bool = false
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()


func _process(_delta: float) -> void:
	if not is_instance_valid(platform_spawner):
		return
	if normal_obstacle_scene == null or crouch_obstacle_scene == null:
		return

	var platforms: Array = platform_spawner.get_platforms()

	for platform in platforms:
		if not is_instance_valid(platform):
			continue
		if spawned_platforms.has(platform):
			continue

		spawned_platforms.append(platform)

		# Leave one platform empty after an obstacle.
		if must_leave_gap:
			must_leave_gap = false
			continue
		if platform.is_in_group(CORNER_GROUP):
			continue
		if platforms.find(platform) < MIN_PLATFORM_DISTANCE:
			continue

		if rng.randf() < OBSTACLE_CHANCE:
			spawn_random_obstacle(platform)
			must_leave_gap = true

	# Remove obstacles when their platforms disappear.
	for platform in obstacle_for_platform.keys():
		if not is_instance_valid(platform):
			var obstacle = obstacle_for_platform[platform]
			if is_instance_valid(obstacle):
				obstacle.queue_free()
			obstacle_for_platform.erase(platform)

	for i in range(spawned_platforms.size() - 1, -1, -1):
		if not is_instance_valid(spawned_platforms[i]):
			spawned_platforms.remove_at(i)


func spawn_random_obstacle(platform: Node3D) -> void:
	var selected_scene: PackedScene
	var obstacle_height: float
	var rotation_offset: float
	var is_crouch_obstacle: bool = false

	if rng.randf() < 0.5:
		selected_scene = normal_obstacle_scene
		obstacle_height = normal_obstacle_height
		rotation_offset = normal_obstacle_rotation_offset
	else:
		selected_scene = crouch_obstacle_scene
		obstacle_height = crouch_obstacle_height
		rotation_offset = crouch_obstacle_rotation_offset
		is_crouch_obstacle = true

	var obstacle := selected_scene.instantiate() as Node3D

	if obstacle == null:
		push_error("Obstacle scene root must inherit Node3D.")
		return

	add_child(obstacle)

	var spawn_position: Vector3 = platform.global_position

	if is_crouch_obstacle:
		var forward: Vector3 = -platform.global_transform.basis.z.normalized()
		var right: Vector3 = platform.global_transform.basis.x.normalized()
		spawn_position += forward * (platform_length / 2.0 - crouch_obstacle_right_offset)
		spawn_position += right * crouch_obstacle_end_offset

	spawn_position.y += obstacle_height

	obstacle.global_position = spawn_position
	obstacle.global_rotation = platform.global_rotation
	obstacle.global_rotation.y += deg_to_rad(rotation_offset)

	obstacle_for_platform[platform] = obstacle


func is_platform_processed(platform: Node3D) -> bool:
	return spawned_platforms.has(platform)


func has_obstacle_on_platform(platform: Node3D) -> bool:
	if not obstacle_for_platform.has(platform):
		return false
	return is_instance_valid(obstacle_for_platform[platform])
