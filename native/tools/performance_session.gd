extends Node
## Controlled in-game harness shared by baseline and optimized release exports.
## Writes only an isolated performance save; never replaces campaign progress.
var app
var started := 0
var previous := 0
var last_operation := 0.0
var transition_step := -1
var segment := ""
var duration := 120.0
var output_path := "user://performance-session.json"
var buckets := {}
var operations: Array=[]
var viewport_rid: RID
var pipeline_keys := {}
var baseline_pipelines := {}
var finished := false
var startup_end := 0
var frame_count := 0
var operation_count := 0
func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--session-seconds="): duration=clampf(float(arg.trim_prefix("--session-seconds=")),12,600)
		if arg.begins_with("--session-output="): output_path=arg.trim_prefix("--session-output=")
	call_deferred("begin_session")
func begin_session() -> void:
	if app==null:
		app=load("res://scenes/campaign.tscn").instantiate()
		get_tree().root.add_child(app)
	if app.get("graphics_preparing")==true: await app.graphics_ready
	app.store.path="user://performance-session-isolated.json"
	app.quality="Balanced"
	app.reduced_motion=false
	app.music_enabled=false
	app.update_audio()
	app.apply_quality()
	app.model.create({"seed":"performance-controlled-2026"})
	var s=app.model.s
	s.stage=3
	s.resources={"energy":180.0,"material":180.0,"insight":180.0}
	s.tech=["catalysis","membrane","heredity","pumps","photosynthesis","armor","oxygen","symbiosis","motility","recycling","multicell","cycles","dormancy"]
	s.lineages=[{"id":0,"name":"Test ancestor","parent":null,"born":0,"trait":"resilient","metabolism":"chemical"},{"id":1,"name":"Test light","parent":0,"born":0,"trait":"efficient","metabolism":"light"},{"id":2,"name":"Test recycler","parent":0,"born":0,"trait":"heat","metabolism":"recycler"}]
	s.nextLineage=3
	s.colonies=[]
	for i in 7:
		s.colonies.append({"site":i,"lineage":i%3,"health":90.0,"population":48.0,"born":0})
		s.ecology.sites[i].rivals=48.0
		s.ecology.sites[i].predators=16.0
		s.ecology.sites[i].mutualists=48.0
	app.playing=true
	app.render_game()
	app.observe_life()
	viewport_rid=get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport_rid,true)
	for key in ClassDB.class_get_integer_constant_list("Performance"):
		if str(key).begins_with("PIPELINE_COMPILATIONS_"):
			pipeline_keys[key]=ClassDB.class_get_integer_constant("Performance",key)
	baseline_pipelines=pipelines()
	started=Time.get_ticks_usec()
	previous=started
	startup_end=started
	print("PERFORMANCE_SESSION_START ",duration,"s / ",RenderingServer.get_video_adapter_name())
func pipelines() -> Dictionary:
	var counts={}
	for key in pipeline_keys: counts[key]=Performance.get_monitor(pipeline_keys[key])
	return counts
func _process(_delta: float) -> void:
	if started==0 or finished: return
	var now=Time.get_ticks_usec()
	var elapsed=float(now-started)/1000000.0
	var wall_ms=float(now-previous)/1000.0
	previous=now
	frame_count+=1
	var phase=elapsed/duration
	var next_segment="dense_observation" if phase<0.25 else ("campaign_actions" if phase<0.6 else ("scene_transitions" if phase<0.85 else "observation_return"))
	segment=next_segment
	if not buckets.has(segment):
		buckets[segment]={"wall_ms":[],"cpu_render_ms":[],"gpu_render_ms":[],"process_ms":[],"draw_calls":[],"nodes":[],"start_pipelines":pipelines(),"end_pipelines":{},"over_33_ms":0,"over_50_ms":0,"over_100_ms":0}
		print("PROFILE_PHASE ",segment)
	var bucket=buckets[segment]
	bucket.wall_ms.append(wall_ms)
	bucket.cpu_render_ms.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid))
	bucket.gpu_render_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid))
	bucket.process_ms.append(Performance.get_monitor(Performance.TIME_PROCESS)*1000.0)
	bucket.draw_calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	bucket.nodes.append(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	if wall_ms>33.333: bucket.over_33_ms+=1
	if wall_ms>50: bucket.over_50_ms+=1
	if wall_ms>100: bucket.over_100_ms+=1
	bucket.end_pipelines=pipelines()
	if segment=="campaign_actions" and elapsed-last_operation>=2.0:
		last_operation=elapsed
		var begin=Time.get_ticks_usec()
		var prior_generations=app.generation_calls
		if app.model.s.pendingEvent!=null:
			var event=app.model.find(app.model.data.events,app.model.s.pendingEvent)
			for choice in event.choices:
				if app.model.afford(app.model.event_cost(choice.cost)):
					app.resolve_event(choice.id)
					break
			app.close_modal()
		else:
			app.model.select(operation_count%7)
			var command=["study","repair","restore","recycle","cooperate","wait"][operation_count%6]
			app.perform(command)
			app.close_modal()
		operation_count+=1
		operations.append({"kind":"campaign_action","ms":float(Time.get_ticks_usec()-begin)/1000.0,"time_s":elapsed,"costs":app.get("last_action_costs") if app.generation_calls>prior_generations else {}})
	if segment=="scene_transitions":
		var step=int((phase-0.6)*duration/4.0)
		if step!=transition_step:
			transition_step=step
			var begin=Time.get_ticks_usec()
			app.set_scope(step%6)
			operations.append({"kind":"scene_switch","scope":step%6,"ms":float(Time.get_ticks_usec()-begin)/1000.0,"time_s":elapsed})
	if segment=="observation_return" and not app.observing:
		var begin=Time.get_ticks_usec()
		app.model.select(0)
		app.observe_life()
		operations.append({"kind":"observation_open","ms":float(Time.get_ticks_usec()-begin)/1000.0,"time_s":elapsed})
	if elapsed>=duration:
		finish_session(elapsed)
	return
func stats(values: Array) -> Dictionary:
	if values.is_empty(): return {}
	var sorted=values.duplicate()
	sorted.sort()
	var total=0.0
	for value in values: total+=value
	return {"mean":total/values.size(),"p50":sorted[int((sorted.size()-1)*0.5)],"p95":sorted[int((sorted.size()-1)*0.95)],"p99":sorted[int((sorted.size()-1)*0.99)],"max":sorted[-1]}
func finish_session(elapsed: float) -> void:
	finished=true
	var summaries={}
	for key in buckets:
		var b=buckets[key]
		summaries[key]={"frames":b.wall_ms.size(),"wall_frame_ms":stats(b.wall_ms),"cpu_render_ms":stats(b.cpu_render_ms),"gpu_render_ms":stats(b.gpu_render_ms),"process_ms":stats(b.process_ms),"draw_calls":stats(b.draw_calls),"nodes":stats(b.nodes),"over_33_ms":b.over_33_ms,"over_50_ms":b.over_50_ms,"over_100_ms":b.over_100_ms,"start_pipelines":b.start_pipelines,"end_pipelines":b.end_pipelines}
	var report={"engine":Engine.get_version_info().string,"platform":OS.get_name(),"gpu":RenderingServer.get_video_adapter_name(),"cpu":OS.get_processor_name(),"renderer":RenderingServer.get_current_rendering_method(),"quality":app.quality,"window_size":str(DisplayServer.window_get_size()),"logical_viewport":str(get_viewport().get_visible_rect().size),"render_scale":get_viewport().scaling_3d_scale,"duration_s":elapsed,"frames":frame_count,"wall_fps":float(frame_count)/elapsed,"fps_cap":Engine.max_fps,"segments":summaries,"operations":operations,"pipeline_start":baseline_pipelines,"pipeline_end":pipelines(),"generation":app.model.s.turn,"graphics_warmup_ms":app.get("graphics_warmup_ms"),"notes":"Wall-clock frame intervals include action and transition stalls. Render timings are Godot viewport timestamps. Controlled fixture, not human play; existing progress untouched."}
	var output=FileAccess.open(output_path,FileAccess.WRITE)
	if output==null:
		push_error("Could not write performance report: "+output_path)
		get_tree().quit(1)
		return
	output.store_string(JSON.stringify(report,"  "))
	output.close()
	for suffix in ["",".backup",".tmp"]:
		if FileAccess.file_exists(app.store.path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(app.store.path+suffix))
	print("PERFORMANCE_SESSION_DONE fps=",report.wall_fps," output=",output_path)
	get_tree().quit()
