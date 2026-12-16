extends SceneTree
func _initialize() -> void:
	var file=FileAccess.open("res://THIRD_PARTY_NOTICES.txt",FileAccess.WRITE)
	file.store_string("LUCA: A Living Universe — engine notices\n\n"+Engine.get_license_text()+"\n\nThird-party license texts\n"+JSON.stringify(Engine.get_license_info(),"  ")+"\n\nCopyright notices\n"+JSON.stringify(Engine.get_copyright_info(),"  "))
	file.close()
	print("Wrote engine and third-party license notices")
	quit()
