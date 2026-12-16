extends SceneTree
func _initialize() -> void:
	var model = load("res://scripts/campaign_model.gd").new()
	model.create()
	assert(model.act("study"))
	assert(model.deserialize(model.serialize()))
	print("PASS native model created, advanced and restored")
	quit()
