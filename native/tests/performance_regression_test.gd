extends SceneTree
const Model=preload("res://scripts/campaign_model.gd")
const Visuals=preload("res://scripts/universe.gd")
const App=preload("res://scripts/campaign.gd")
func _initialize() -> void:
	call_deferred("run_test")
func run_test() -> void:
	var view=Visuals.new()
	view.preview_ui_enabled=false
	root.add_child(view)
	await process_frame
	var first_scene=view.scene_root
	view.show_scope(4)
	var habitat=view.scene_root
	var life=view.living
	var model=Model.new()
	model.create()
	model.s.tech=["membrane","pumps","armor","motility","multicell"]
	view.connect_campaign(model)
	var built=life.agents_constructed
	var initial_agent=life.agents[0].node
	model.s.selected=1
	model.s.colonies.append({"site":1,"lineage":0,"health":90,"population":22,"born":0})
	view.connect_campaign(model)
	assert(life.agents_constructed<=built+2)
	assert(initial_agent in life.agents.map(func(a): return a.node))
	model.s.tech.append("cycles")
	view.connect_campaign(model)
	assert(life.agents_constructed<=built+2)
	view.show_scope(3)
	assert(view.scene_root==first_scene)
	assert(not habitat.visible and habitat.process_mode==Node.PROCESS_MODE_DISABLED)
	view.show_scope(4)
	assert(view.scene_root==habitat and view.living==life)
	view.set_motion_enabled(false)
	view.show_scope(1)
	view.show_scope(4)
	assert(not life.motion_enabled and not life.is_processing())
	view.set_motion_enabled(true)
	for index in 6: view.show_scope(index)
	assert(view.scene_cache.size()==6)
	for index in 6: view.show_scope(index)
	assert(view.scene_cache.size()==6)
	var independent=Model.new()
	independent.create({"seed":"independent-catalog-test"})
	var prior=independent.s.sites[0].nutrients
	model.s.sites[0].nutrients=0
	assert(independent.s.sites[0].nutrients==prior)
	assert(not model.data.habitats[0].has("nutrients"))
	var app=App.new()
	root.add_child(app)
	await process_frame
	app.store.path="user://performance-ui-regression.json"
	app.model.create()
	app.model.s.stage=3
	app.model.s.tech=["catalysis","membrane","heredity","pumps","symbiosis"]
	app.playing=true
	app.active_tab=0
	app.render_game()
	var archive=app.archive_panel
	var before=model.serialize()
	app.model.s.resources.insight=0
	app.render_game()
	assert(app.archive_panel==archive)
	var research_button=find_research(archive,"cycles")
	assert(research_button!=null and research_button.disabled)
	app.model.s.resources={"energy":100,"material":100,"insight":100}
	app.render_game()
	assert(app.archive_panel==archive and not research_button.disabled)
	app.model.s.tech.append("cycles")
	app.render_game()
	assert(app.archive_panel!=archive)
	assert(model.serialize()==before)
	app.model.s.colonies.append({"site":1,"lineage":0,"health":22.0,"population":20.0,"born":0})
	var reused_content=app.content
	app.model.select(1)
	app.render_game()
	assert(app.content==reused_content)
	assert(app.bindings.site.text.begins_with("Iron cathedral"))
	assert("22% integrity" in app.bindings.nodes[1].text)
	app.model.s.ecology.sites[1].wards=3
	app.render_game()
	assert(app.bindings.wards.visible and "3 generations" in app.bindings.wards.text)
	app.model.create()
	app.model.s.tech=["catalysis","membrane"]
	app.model.s.resources={"energy":10,"material":10,"insight":20}
	app.render_game()
	var goal_content=app.content
	assert(not app.bindings.ascend.visible)
	app.model.s.resources.energy=35
	app.model.s.resources.material=25
	app.render_game()
	assert(app.content==goal_content and app.bindings.ascend.visible)
	assert(app.bindings.goals[2].text.begins_with("✓"))
	print("PASS performance regressions: scene reuse, hidden-scene suspension, pooled agents, nonvisual adaptations, motion across scopes, archive reuse and research affordability refresh")
	quit()
func find_research(node: Node,id: String) -> Button:
	if node is Button and node.get_meta("callback_method","")=="perform":
		var args=node.get_meta("callback_args",[])
		if args.size()==2 and args[0]=="research" and args[1].id==id: return node
	for child in node.get_children():
		var result=find_research(child,id)
		if result!=null: return result
	return null
