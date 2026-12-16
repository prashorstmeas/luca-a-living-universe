extends SceneTree
const App=preload("res://scripts/campaign.gd")
var ui: Node
var failure := false
func _initialize() -> void:
	call_deferred("run_test")
func descendants(node: Node) -> Array:
	var result=[node]
	for c in node.get_children(): result.append_array(descendants(c))
	return result
func press_method(method: String, args: Array=[]) -> bool:
	for n in descendants(ui.layer):
		if n is Button and not n.disabled and n.get_meta("callback_method","")==method and n.get_meta("callback_args",[])==args:
			n.pressed.emit()
			return true
	push_error("UI button missing or disabled: "+method+str(args))
	failure=true
	return false
func press_text(text: String) -> bool:
	for n in descendants(ui):
		if n is Button and not n.disabled and n.text==text:
			n.pressed.emit()
			return true
	push_error("UI button missing: "+text)
	failure=true
	return false
func run_test() -> void:
	ui=App.new()
	ui.ecosystem_enabled=false
	root.add_child(ui)
	await process_frame
	ui.store.path="user://test-ui-universe.json"
	ui.new_game()
	var traces=JSON.parse_string(FileAccess.get_file_as_string("res://tests/reference_traces.json"))
	var trace=traces[7]
	# Recreate the reference world's conditions using the actual setup controls.
	ui.show_menu()
	ui.source_world.select(1)
	ui.difficulty.select(0)
	ui.universe_seed.text=trace.options.seed
	ui.new_game()
	for command in trace.commands:
		ui.model.set_policy(command.policy)
		ui.select_site(int(command.selected))
		await process_frame
		if command.op=="resolve":
			ui.check_modal()
			var e=ui.model.find(ui.model.data.events,ui.model.s.pendingEvent)
			var choice=ui.model.find(e.choices,command.args[0])
			var cost=ui.model.event_cost(choice.cost)
			press_text(choice.name+"\n"+choice.text+("\nActual cost: "+ui.cost_text(cost) if not cost.is_empty() else ""))
		elif command.op=="ascend": press_method("next_epoch")
		else:
			var action=command.args[0]
			var args=command.args[1] if command.args.size()>1 else {}
			match action:
				"branch":
					press_method("branch_dialog")
					var options=descendants(ui.modal).filter(func(n): return n is OptionButton)
					var mets=ui.model.data.metabolisms.filter(func(m): return m.requires==null or ui.model.has_tech(m.requires))
					for i in mets.size():
						if mets[i].id==args.metabolism: options[0].select(i)
					for i in ui.model.data.traits.size():
						if ui.model.data.traits[i].id==args.trait: options[1].select(i)
					press_text("Branch this colony")
				"colonize","launch":
					press_method("source_dialog",[action])
					var options=descendants(ui.modal).filter(func(n): return n is OptionButton)
					var sources=ui.model.s.lineages.filter(func(l): return ui.model.s.colonies.any(func(c): return c.lineage==l.id and (action=="launch" or c.population>=12)))
					for i in sources.size():
						if sources[i].id==args.lineage: options[0].select(i)
					press_text("Launch ark" if action=="launch" else "Establish colony")
				"research": press_method("perform",[action,args])
				_: press_method("perform",[action])
		await process_frame
		if failure or ui.model.s.turn!=command.expected.turn:
			push_error("UI failed at "+str(command))
			quit(1)
			return
		ui.close_modal()
	if ui.model.s.status!="won":
		push_error("UI campaign did not reach ending")
		quit(1)
		return
	print("PASS native UI: all five epochs, events, research, branching, colonization, arks, and victory through Button signals")
	var restored=load("res://scripts/campaign_model.gd").new()
	assert(ui.store.restore(restored) and restored.s.status=="won")
	print("PASS native UI: completed campaign save restores")
	for suffix in ["",".backup",".tmp"]:
		if FileAccess.file_exists(ui.store.path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.store.path+suffix))
	quit()
