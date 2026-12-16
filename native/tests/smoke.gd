extends SceneTree

func _initialize() -> void:
	call_deferred("run_test")

func run_test() -> void:
	var scene = load("res://scenes/universe.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	for index in 6:
		scene.show_scope(index)
		await process_frame
		assert(scene.scene_root.get_child_count() > 0)
		print("PASS native scene: ", scene.SCOPES[index])
	quit()
