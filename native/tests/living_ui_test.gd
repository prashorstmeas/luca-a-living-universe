extends SceneTree
const Bot=preload("res://tests/playtester.gd")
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
	root.add_child(ui)
	await process_frame
	ui.store.path="user://test-living-ui.json"
	ui.ecosystem_enabled=true
	ui.new_game()
	ui.model.s.stage=2
	ui.model.s.resources={"energy":150,"material":150,"insight":150}
	ui.model.s.ecology.sites[0].predators=12
	ui.model.s.ecology.sites[0].detritus=30
	for action in ["protect","cooperate","recycle","limit_rivals"]:
		ui.render_game()
		var before=ui.model.s.turn
		press_method("perform",[action])
		await process_frame
		assert(ui.model.s.turn==before+1)
		if ui.model.s.pendingEvent!=null:
			var event=ui.model.find(ui.model.data.events,ui.model.s.pendingEvent)
			ui.resolve_event(event.choices[-1].id)
	ui.observe_life()
	await process_frame
	assert(ui.observing and is_instance_valid(ui.visuals.living))
	var frozen=ui.model.serialize()
	for i in 8: await process_frame
	assert(ui.model.serialize()==frozen)
	press_method("render_game")
	ui.show_menu()
	ui.source_world.select(1)
	ui.difficulty.select(1)
	ui.universe_seed.text="living-ui-campaign"
	ui.new_game()
	var moves=0
	while ui.model.s.status=="playing" and moves<500:
		var plan=Bot.choose(ui.model,"mixed")
		if plan.has("site"): ui.model.select(int(plan.site))
		ui.render_game()
		await process_frame
		if plan.op=="resolve":
			ui.check_modal()
			var e=ui.model.find(ui.model.data.events,ui.model.s.pendingEvent)
			var choice=ui.model.find(e.choices,plan.id)
			var cost=ui.model.event_cost(choice.cost)
			press_text(choice.name+"\n"+choice.text+("\nActual cost: "+ui.cost_text(cost) if not cost.is_empty() else ""))
		elif plan.op=="ascend": press_method("next_epoch")
		else:
			var action=plan.action
			var args=plan.get("args",{})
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
		ui.close_modal()
		moves+=1
		if failure:
			quit(1)
			return
	assert(ui.model.s.status=="won")
	assert(ui.model.s.has("ecology"))
	var restored=load("res://scripts/campaign_model.gd").new()
	assert(ui.store.restore(restored) and restored.s.status=="won" and restored.s.version==2)
	print("PASS living UI: four ecological actions, observation without time drift, full campaign and version-2 save restore")
	for suffix in ["",".backup",".tmp"]:
		if FileAccess.file_exists(ui.store.path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.store.path+suffix))
	quit()
