class_name NativeSaveStore
extends RefCounted
var path := "user://universe-v2.json"
var message := ""
func write(model: RefCounted) -> bool:
	var text = model.serialize()
	var verifier = load("res://scripts/campaign_model.gd").new()
	if not verifier.deserialize(text):
		message = "Save validation failed: " + verifier.error
		return false
	if FileAccess.file_exists(path):
		var prior = FileAccess.get_file_as_string(path)
		if verifier.deserialize(prior):
			var backup = FileAccess.open(path+".backup", FileAccess.WRITE)
			if backup == null:
				message = "Could not write the recovery backup. Export a save."
				return false
			backup.store_string(prior)
			backup.close()
	var temp = FileAccess.open(path+".tmp",FileAccess.WRITE)
	if temp == null:
		message = "Could not save progress. Use Export save."
		return false
	temp.store_string(text)
	temp.flush()
	temp.close()
	var result = DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"), ProjectSettings.globalize_path(path))
	message = "Saved generation " + str(model.s.turn) if result==OK else "Could not replace save file. Use Export save."
	return result==OK
func restore(model: RefCounted) -> bool:
	var candidates=[path,path+".backup"]
	if path=="user://universe-v2.json" and not exists_current():
		candidates=["user://universe.json","user://universe.json.backup"]
	for candidate in candidates:
		if FileAccess.file_exists(candidate) and model.deserialize(FileAccess.get_file_as_string(candidate)):
			message = "Restored previous valid generation." if candidate.ends_with(".backup") else "Journey restored."
			return true
	message = "No valid native save found. You can import an exported browser save."
	return false
func exists_current() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path+".backup")
func exists() -> bool:
	return exists_current() or (path=="user://universe-v2.json" and (FileAccess.file_exists("user://universe.json") or FileAccess.file_exists("user://universe.json.backup")))
