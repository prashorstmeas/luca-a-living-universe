extends SceneTree
const Model=preload("res://scripts/campaign_model.gd")
const Visuals=preload("res://scripts/universe.gd")
func _initialize() -> void:
	call_deferred("run_test")
func run_test() -> void:
	var view=Visuals.new()
	view.preview_ui_enabled=false
	root.add_child(view)
	await process_frame
	view.show_scope(4)
	var m=Model.new()
	m.create()
	view.connect_campaign(m)
	var life=view.living
	assert(life.agents.size()>=6 and life.agents.size()<=56)
	assert(life.agents.filter(func(a): return a.kind=="grazer").is_empty())
	var baseline=life.agents.filter(func(a): return a.kind=="player")[0]
	assert(not is_instance_valid(baseline.tail))
	var basic_parts=baseline.node.get_child_count()
	m.s.tech=["membrane","pumps","armor","motility","multicell"]
	m.s.stage=2
	m.s.ecology.sites[0].predators=12
	view.connect_campaign(m)
	var evolved=life.agents.filter(func(a): return a.kind=="player")[0]
	assert(is_instance_valid(evolved.tail))
	assert(evolved.node.get_child_count()>basic_parts)
	assert(life.agents.filter(func(a): return a.kind=="grazer").size()==6)
	var game_before=m.serialize()
	for i in 12: await process_frame
	assert(m.serialize()==game_before)
	view.set_motion_enabled(false)
	var pos=evolved.node.position
	for i in 8: await process_frame
	assert(evolved.node.position==pos)
	view.set_motion_enabled(true)
	m.site(0).nutrients=0
	view.connect_campaign(m)
	assert(life.nutrient_count==0)
	life.set_low_quality(true)
	assert(life.particles.multimesh.visible_instance_count==80)
	print("PASS living view: adapted morphology, predators, bounded agents, no simulation drift, pause, depleted food, low quality")
	quit()
