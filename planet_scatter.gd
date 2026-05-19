@tool
extends Node3D

@export var asset_scene: PackedScene
@export var planet_radius: float = 300.0
@export var count: int = 50
@export var random_scale_min: float = 0.8
@export var random_scale_max: float = 1.2
@export var run_scatter: bool = false :
	set(value):
		if value and Engine.is_editor_hint():
			_scatter()
			run_scatter = false

func _scatter() -> void:
	for child in get_children():
		child.queue_free()

	if not asset_scene:
		print("No asset assigned!")
		return

	for i in count:
		var instance = asset_scene.instantiate()
		add_child(instance)
		instance.owner = get_tree().edited_scene_root

		# Random point on sphere surface
		var random_dir = Vector3(
			randf_range(-1.0, 1.0),
			randf_range(-1.0, 1.0),
			randf_range(-1.0, 1.0)
		).normalized()

		# Place on surface
		instance.global_position = get_parent().global_position + random_dir * (planet_radius + 0.5)

		# Up points AWAY from planet center (outward)
		var up = random_dir
		var ref = Vector3.RIGHT if abs(up.dot(Vector3.UP)) > 0.99 else Vector3.UP
		var forward = ref.cross(up).normalized()
		var right = up.cross(forward).normalized()
		instance.global_transform.basis = Basis(right, up, -forward)

		# Flip 180 so roots face down, leaves face up
		instance.rotate(forward, deg_to_rad(180))

		# Random scale
		var scale_val = randf_range(random_scale_min, random_scale_max)
		instance.scale = Vector3(scale_val, scale_val, scale_val)

		# Random rotation around up axis so they face different directions
		instance.rotate(up, randf_range(0, TAU))

	print("Scattered ", count, " assets!")
