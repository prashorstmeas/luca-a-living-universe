extends SceneTree
var checks := 0
var failed := false
const Model=preload("res://scripts/campaign_model.gd")
const Store=preload("res://scripts/save_store.gd")
func _initialize() -> void:
	call_deferred("run_tests")
func check(condition: bool, message: String) -> void:
	checks+=1
	if not condition:
		failed=true
		push_error("FAIL "+message)
func equivalent(actual: Variant, expected: Variant, location: String) -> bool:
	if (actual is float or actual is int) and (expected is float or expected is int):
		if absf(float(actual)-float(expected))>0.000001:
			push_error("Mismatch at "+location+": "+str(actual)+" != "+str(expected))
			return false
		return true
	if expected is Array:
		if not (actual is Array) or actual.size()!=expected.size(): return false
		for i in expected.size():
			if not equivalent(actual[i],expected[i],location+"/"+str(i)): return false
		return true
	if expected is Dictionary:
		if not (actual is Dictionary): return false
		for key in expected:
			if not actual.has(key) or not equivalent(actual[key],expected[key],location+"/"+key): return false
		return true
	return actual==expected
func run_tests() -> void:
	var traces=JSON.parse_string(FileAccess.get_file_as_string("res://tests/reference_traces.json"))
	for trace in traces:
		var m=Model.new()
		m.create(trace.options.merged({"ecology":false}))
		check(equivalent(m.s,trace.initial,"initial"),"deterministic starting state")
		for command in trace.commands:
			m.select(int(command.selected))
			m.set_policy(command.policy)
			var ok=false
			match command.op:
				"act": ok=m.act(command.args[0],command.args[1] if command.args.size()>1 else {})
				"resolve": ok=m.resolve(command.args[0])
				"ascend": ok=m.ascend()
			check(ok,"valid reference command "+str(command))
			if not equivalent(m.s,command.expected,"generation "+str(m.s.turn)):
				check(false,"native/browser rule parity")
				quit(1)
				return
		check(m.s.status=="won","full native campaign victory")
		var restored=Model.new()
		check(restored.deserialize(m.serialize()),"load completed native universe")
		check(equivalent(restored.s,m.s,"save"),"lossless save round trip")
		print("PASS native/browser parity: ",trace.options.world," / ",trace.options.difficulty," / ",m.s.turn," generations")
	var m=Model.new()
	m.create()
	var before=m.serialize()
	check(not m.act("research",{"id":"arks"}),"reject unmet research")
	check(m.serialize()==before,"invalid action changes no state")
	m.s.pendingEvent="heat"
	m.s.colonies[0].health=1
	check(m.resolve("exploit") and m.s.status=="lost","native extinction")
	check(not m.act("study"),"terminal actions rejected")
	m.create()
	for field in ["resources","colonies","lineages","sites","missions","log","effects","rng"]:
		var envelope=JSON.parse_string(m.serialize())
		envelope.state[field]="broken"
		var bad=Model.new()
		check(not bad.deserialize(JSON.stringify(envelope)),"reject malformed "+field)
	var importer=Model.new()
	check(importer.deserialize(JSON.stringify({"game":"LUCA: A Living Universe","version":1,"state":traces[0].initial}))==false,"reject partial save")
	var store=Store.new()
	store.path="user://test-native-save.json"
	check(store.write(m),"write native save")
	m.act("study")
	check(store.write(m),"write next generation with backup")
	var file=FileAccess.open(store.path,FileAccess.WRITE)
	file.store_string("{broken")
	file.close()
	check(store.restore(importer) and importer.s.turn==0,"recover previous valid save")
	for suffix in ["",".backup",".tmp"]:
		if FileAccess.file_exists(store.path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path+suffix))
	print("Native model test assertions: ",checks)
	quit(1 if failed else 0)
