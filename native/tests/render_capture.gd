extends SceneTree
func _initialize() -> void:
	call_deferred("run_capture")
func run_capture() -> void:
	var app=load("res://scripts/campaign.gd").new()
	root.add_child(app)
	var prefix="user://native-capture"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-prefix="): prefix=arg.trim_prefix("--capture-prefix=")
	await app.capture_views(prefix)
