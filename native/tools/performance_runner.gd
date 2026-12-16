extends SceneTree
func _initialize() -> void:
	call_deferred("run_profile")
func run_profile() -> void:
	print("PERFORMANCE_RUNNER loaded")
	var path=get_script().resource_path.get_base_dir().path_join("performance_session.gd")
	var probe=load(path).new()
	root.add_child(probe)
