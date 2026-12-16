extends Node
## Native desktop campaign UI. All gameplay executes in GDScript.
const Ecology = preload("res://scripts/ecology.gd")
signal graphics_ready
var graphics_preparing := false
var graphics_warmup_ms := 0.0
var ecosystem_enabled := true
var observing := false
const Model = preload("res://scripts/campaign_model.gd")
const Store = preload("res://scripts/save_store.gd")
const Visuals = preload("res://scripts/universe.gd")
var model = Model.new()
var store = Store.new()
var visuals: Node3D
var layer: CanvasLayer
var screen: VBoxContainer
var content: HBoxContainer
var status: Label
var modal: Window
var file_dialog: FileDialog
var source_world: OptionButton
var difficulty: OptionButton
var universe_seed: LineEdit
var playing := false
var preview := false
var preview_time := 0.0
var last_scope := -1
var star_view := false
var active_tab := 0
var tab_scroll := 0
var archive_panel: Control
var archive_key := ""
var layout_key := ""
var bindings: Dictionary={}
var quality := "Balanced"
var reduced_motion := false
var music_enabled := false
var audio: AudioStreamPlayer
var settings_path := "user://settings.json"
var history_status := ""
var generation_calls := 0
var last_action_costs: Dictionary={}
var benchmark := false
var bench_started := 0
var bench_previous_us := 0
var bench_frames := 0
var bench_deltas: Array = []
var bench_scope := 0
var bench_samples: Array = []

func _ready() -> void:
	Engine.max_fps = 60
	read_settings()
	visuals = Visuals.new()
	visuals.preview_ui_enabled = false
	add_child(visuals)
	layer = CanvasLayer.new()
	add_child(layer)
	build_theme()
	apply_quality()
	update_audio()
	show_menu()
	if DisplayServer.get_name()!="headless":
		graphics_preparing=true
		prepare_graphics.call_deferred()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capture-prefix="):
			capture_views.call_deferred(argument.trim_prefix("--capture-prefix="))
	if "--profile-session" in OS.get_cmdline_user_args():
		var probe=load("res://tools/performance_session.gd").new()
		probe.app=self
		add_child(probe)
	if "--benchmark" in OS.get_cmdline_user_args():
		benchmark = true
		preview = false
		bench_started = Time.get_ticks_msec()
		set_scope(0)
		if "--software-test" in OS.get_cmdline_user_args():
			quality="Low"
			apply_quality()

func build_theme() -> void:
	var theme = Theme.new()
	theme.default_font_size = 15
	var panel = StyleBoxFlat.new()
	panel.bg_color = Color(0.025,0.075,0.09,0.93)
	panel.border_color = Color("34534c")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(7)
	panel.content_margin_left = 18
	panel.content_margin_right = 18
	panel.content_margin_top = 16
	panel.content_margin_bottom = 16
	theme.set_stylebox("panel","PanelContainer",panel)
	var button = panel.duplicate()
	button.bg_color=Color("133132")
	button.set_content_margin_all(10)
	theme.set_stylebox("normal","Button",button)
	var hover = button.duplicate()
	hover.bg_color=Color("294f45")
	theme.set_stylebox("hover","Button",hover)
	theme.set_stylebox("pressed","Button",hover)
	theme.set_stylebox("focus","Button",hover)
	theme.set_color("font_color","Label",Color("e8eddc"))
	var base = Control.new()
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.theme=theme
	base.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(base)
	var margin=MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,20)
	base.add_child(margin)
	screen=VBoxContainer.new()
	screen.add_theme_constant_override("separation",12)
	margin.add_child(screen)

func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
func label(text: String, parent: Node, size := 15, muted := false) -> Label:
	var item=Label.new()
	item.text=text
	item.add_theme_font_size_override("font_size",size)
	if muted: item.add_theme_color_override("font_color",Color("99b4a7"))
	item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	item.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(item)
	return item
func button(text: String, parent: Node, callback: Callable, disabled := false) -> Button:
	var item=Button.new()
	item.text=text
	item.disabled=disabled
	item.pressed.connect(callback)
	item.set_meta("callback_method",callback.get_method())
	item.set_meta("callback_args",callback.get_bound_arguments())
	item.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(item)
	return item
func column(parent: Node, width := 0) -> VBoxContainer:
	var panel=PanelContainer.new()
	if width>0: panel.custom_minimum_size.x=width
	panel.size_flags_vertical=Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var box=VBoxContainer.new()
	box.add_theme_constant_override("separation",10)
	panel.add_child(box)
	return box
func scroll_column(parent: Node, width := 0) -> VBoxContainer:
	var panel=PanelContainer.new()
	panel.custom_minimum_size.x=width
	panel.size_flags_vertical=Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var scroll=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var box=VBoxContainer.new()
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation",10)
	scroll.add_child(box)
	return box
func header() -> void:
	var row=HBoxContainer.new()
	screen.add_child(row)
	var wordmark=label("L U C A   /   A LIVING UNIVERSE",row,21)
	wordmark.autowrap_mode=TextServer.AUTOWRAP_OFF
	wordmark.custom_minimum_size.x=400
	button("Guide",row,guide)
	button("Settings",row,settings_dialog)
	if playing:
		button("Export save",row,export_dialog)
		button("Save & menu",row,func(): save_game(); show_menu())
	else:
		button("Import save",row,import_dialog)
	for child in row.get_children():
		if child is Button:
			child.size_flags_horizontal=Control.SIZE_SHRINK_END
			child.custom_minimum_size.x=110

func show_menu() -> void:
	layout_key=""
	bindings.clear()
	archive_panel=null
	archive_key=""
	playing=false
	preview=false
	close_modal()
	clear(screen)
	header()
	set_scope(3)
	var row=HBoxContainer.new()
	row.size_flags_vertical=Control.SIZE_EXPAND_FILL
	screen.add_child(row)
	var left=scroll_column(row,510)
	label("FROM THE FIRST GRADIENT TO THE DISTANT STARS",left,12,true)
	label("Life is a possibility.\nMake it persist.",left,42)
	label("Five epochs. One living story.\nA native 3D strategy campaign.",left,18,true)
	label("Starting world",left)
	source_world=OptionButton.new()
	for w in model.data.worlds: source_world.add_item(w.name+" — "+w.tag)
	left.add_child(source_world)
	var world_info=label(model.data.worlds[0].description,left,15,true)
	source_world.item_selected.connect(func(i): world_info.text=model.data.worlds[i].description; tint_planet(model.data.worlds[i]))
	label("Difficulty",left)
	difficulty=OptionButton.new()
	for text in ["Gentle · explore","Standard · adapt","Severe · endure"]: difficulty.add_item(text)
	difficulty.select(1)
	left.add_child(difficulty)
	label("Universe seed",left)
	universe_seed=LineEdit.new()
	universe_seed.text="a-living-universe"
	universe_seed.max_length=48
	left.add_child(universe_seed)
	var eco_toggle=CheckButton.new()
	eco_toggle.text="Living ecosystem · rivals, grazers and mutualists"
	eco_toggle.button_pressed=ecosystem_enabled
	eco_toggle.toggled.connect(func(value): ecosystem_enabled=value)
	left.add_child(eco_toggle)
	button("Begin a new universe",left,confirm_new)
	button("Continue saved universe",left,resume_game,not store.exists())
	button("Watch cosmic prologue",left,start_prologue)
	label("Native Godot · "+RenderingServer.get_current_rendering_method()+"\nNo browser or network connection required.",left,12,true)
	status=label(store.message if not store.message.is_empty() else "Select a world to begin.",screen,13,true)

func confirm_new() -> void:
	if not store.exists(): new_game(); return
	var box=dialog("Begin a different universe?")
	label("Your current native save will be replaced. Export it first if you want to keep it.",box)
	button("Begin anew",box,new_game)
	button("Keep the current universe",box,close_modal)
func new_game() -> void:
	var options={"world":model.data.worlds[source_world.selected].id,"difficulty":["gentle","standard","severe"][difficulty.selected],"seed":universe_seed.text,"ecology":ecosystem_enabled}
	model.create(options)
	playing=true
	star_view=false
	history_status=""
	close_modal()
	save_game()
	render_game()
func resume_game() -> void:
	if not store.restore(model): status.text=store.message; return
	playing=true
	star_view=model.s.stage==4
	history_status=""
	render_game()
	check_modal()
func save_game() -> void:
	if model.s.is_empty(): return
	store.write(model)
func perform(action: String,args: Dictionary={}) -> void:
	var began=Time.get_ticks_usec()
	var ok=model.act(action,args)
	last_action_costs={"model_ms":float(Time.get_ticks_usec()-began)/1000.0}
	if not ok:
		if is_instance_valid(status): status.text=model.error
		return
	generation_calls+=1
	close_modal()
	var save_begin=Time.get_ticks_usec()
	save_game()
	last_action_costs.save_ms=float(Time.get_ticks_usec()-save_begin)/1000.0
	var ui_begin=Time.get_ticks_usec()
	render_game()
	last_action_costs.ui_and_visual_ms=float(Time.get_ticks_usec()-ui_begin)/1000.0
	check_modal()
func next_epoch() -> void:
	if not model.ascend(): status.text=model.error; return
	star_view=model.s.stage==4
	if star_view: model.select(10)
	save_game()
	render_game()
	check_modal()
func render_game() -> void:
	var c_for_layout=model.colony(model.s.selected)
	var new_layout_key=str([model.s.world,model.s.seed,model.s.stage,model.s.tech,active_tab,star_view,model.s.status,c_for_layout.is_empty(),model.s.has("ecology")])
	if active_tab==0 and new_layout_key==layout_key and is_instance_valid(content) and not observing:
		refresh_campaign()
		return
	layout_key=new_layout_key
	bindings={"goals":[],"nodes":{}}
	var desired_archive_key=str(model.s.stage)+str(model.s.tech)+str(active_tab)
	if active_tab==0 and desired_archive_key==archive_key and is_instance_valid(archive_panel) and is_instance_valid(archive_panel.get_parent()) and not archive_panel.get_parent().is_queued_for_deletion():
		archive_panel.get_parent().remove_child(archive_panel)
	else:
		archive_panel=null
	archive_key=desired_archive_key
	observing=false
	playing=true
	preview=false
	clear(screen)
	header()
	var s=model.s
	var top=HBoxContainer.new()
	screen.add_child(top)
	var f=model.forecast()
	for key in ["energy","material","insight"]:
		tracked_label("resource_"+key,"%s   %d    (%+.1f / gen)" %[key.to_upper(),s.resources[key],f[key]],top,18)
	tracked_label("generation","%s  /  GENERATION %03d" %[model.world().name,s.turn],top,16,true)
	content=HBoxContainer.new()
	content.add_theme_constant_override("separation",14)
	content.size_flags_vertical=Control.SIZE_EXPAND_FILL
	screen.add_child(content)
	var left=scroll_column(content,290)
	var stage=model.data.stages[int(s.stage)]
	label("EPOCH %d / %s" %[s.stage+1,stage.short],left,12,true)
	label(stage.title,left,27)
	label(stage.text,left,14,true)
	var goals=model.goals()
	for i in goals.size(): bindings.goals.append(label(("✓  " if goals[i] else "○  ")+stage.goals[i],left,14))
	bindings.ascend=button("Complete the journey" if s.stage==4 else "Enter the next epoch →",left,next_epoch)
	bindings.ascend.visible=model.ready()
	label(stage.hint,left,13,true)
	label("Living system priority",left)
	var policy=OptionButton.new()
	var policies=["balanced","growth","conserve","study"]
	for name_policy in ["Balance · steady growth","Growth · reproduction","Repair · preserve integrity","Study · gain insight"]: policy.add_item(name_policy)
	policy.select(policies.find(s.policy))
	policy.disabled=s.status!="playing"
	left.add_child(policy)
	bindings.policy=policy
	policy.item_selected.connect(func(i): model.set_policy(policies[i]); save_game(); render_game())
	tracked_label("climate","Climate stability   %d%%\nEnvironmental oxygen   %d%%" %[s.stability,s.oxygen],left,15,true)
	tracked_label("population","Population %d · Living lineages %d" %[model.population(),model.diversity()],left,14)
	var until=maxi(0,s.eventAt-s.turn)
	tracked_label("outlook",(model.find(model.data.events,s.nextEvent).name if model.has_tech("sensing") else "Environmental change")+" in "+str(until)+" generations.",left,13,true)
	var center=VBoxContainer.new()
	center.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	content.add_child(center)
	label("THE LIVING ATLAS",center,12,true)
	label("Neighboring stars" if star_view else model.world().name+" · "+stage.name,center,25)
	var spacer=Control.new()
	spacer.size_flags_vertical=Control.SIZE_EXPAND_FILL
	spacer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	center.add_child(spacer)
	var scopes=HBoxContainer.new()
	center.add_child(scopes)
	if s.stage==4:
		button("Homeworld",scopes,func(): star_view=false;model.select(0);render_game())
		button("Stars",scopes,func(): star_view=true;model.select(10);render_game())
	var nodes=GridContainer.new()
	nodes.columns=3
	center.add_child(nodes)
	for n in (model.data.stars if star_view else model.data.habitats):
		var c=model.colony(n.id)
		var title=n.name
		if not c.is_empty(): title+="\n%d organisms · %d%% integrity" %[c.population,c.health]
		elif n.stage>s.stage: title+=" · epoch "+str(int(n.stage)+1)
		else:
			for m in s.missions:
				if m.site==n.id: title+=" · arrives in "+str(m.remaining)
		var b=button(title,nodes,select_site.bind(int(n.id)))
		bindings.nodes[int(n.id)]=b
		b.add_theme_font_size_override("font_size",11)
		b.tooltip_text=n.kind+" · Select this habitat"
		if n.id==s.selected: b.modulate=Color("b8edce")
	var n=model.site(s.selected)
	var c=model.colony(s.selected)
	tracked_label("site",n.name+"  /  "+n.kind.to_upper(),center,20)
	tracked_label("nutrients","Nutrients %d%% · Chemical gradient %.1f× · Light %.1f×" %[n.nutrients,n.gradient,n.light],center,12,true)
	if not c.is_empty():
		var l=model.lineage(c.lineage)
		tracked_label("lineage",l.name+" · "+model.find(model.data.metabolisms,l.metabolism).name+" · "+model.find(model.data.traits,l.trait).name,center,13,true)
	var actions=GridContainer.new()
	actions.columns=3
	center.add_child(actions)
	var blocked=s.status!="playing" or s.pendingEvent!=null
	button("Harvest\n+14 energy · +12 material",actions,perform.bind("harvest"),blocked or c.is_empty() or n.nutrients<15)
	button("Study\n+8 insight",actions,perform.bind("study"),blocked)
	button("Repair\n10 energy · 8 material",actions,perform.bind("repair"),blocked or c.is_empty() or not model.afford({"energy":10,"material":8}))
	button("Restore habitat\n12 energy · 10 material",actions,perform.bind("restore"),blocked or c.is_empty() or not model.afford({"energy":12,"material":10}))
	button("Branch lineage",actions,branch_dialog,blocked or c.is_empty() or not model.has_tech("heredity") or not model.afford({"energy":10,"material":12,"insight":16}))
	var action="launch" if n.id>=10 else "colonize"
	var disabled=blocked or not c.is_empty() or n.stage>s.stage or s.stage<1
	if action=="launch": disabled=disabled or not model.has_tech("arks") or s.missions.any(func(m): return m.site==n.id) or not model.afford(model.launch_cost())
	else: disabled=disabled or not model.afford(model.colonize_cost())
	button("Launch seed ark" if n.id>=10 else "Colonize",actions,source_dialog.bind(action),disabled)
	button("Next generation →",center,perform.bind("wait"),blocked)
	label("Every action advances one generation. Habitat selection is free.",center,11,true)
	button("Observe the living habitat ↗",center,observe_life)
	build_ecology_controls(left)
	build_archive()
	status=label(store.message,screen,13,true)
	update_visuals()

func select_site(id: int) -> void:
	model.select(id)
	render_game()
func build_archive() -> void:
	if active_tab==0 and is_instance_valid(archive_panel) and archive_panel.get_parent()==null:
		content.add_child(archive_panel)
		refresh_research_buttons(archive_panel)
		return
	var right=scroll_column(content,305)
	archive_panel=right.get_parent().get_parent() if active_tab==0 else null
	var tabs=HBoxContainer.new()
	right.add_child(tabs)
	for i in 3:
		button(["Adaptations","Lineages","Chronicle"][i],tabs,func(): active_tab=i;render_game())
	if active_tab==0:
		for t in model.data.techs:
			if t.stage>model.s.stage: continue
			if model.has_tech(t.id):
				label("✓ "+t.name,right,14,true)
				continue
			label(t.name,right,17)
			label(t.description,right,13,true)
			var reason=model.research_reason(t.id)
			var b=button("Develop · "+cost_text(t.cost),right,perform.bind("research",{"id":t.id}),not reason.is_empty() or model.s.status!="playing")
			b.tooltip_text=reason
	elif active_tab==1:
		for l in model.s.lineages:
			label(l.name,right,19)
			label(model.find(model.data.metabolisms,l.metabolism).name+" · "+model.find(model.data.traits,l.trait).name,right,13,true)
			var count=model.s.colonies.filter(func(c): return c.lineage==l.id).size()
			label(str(count)+" colonies · generation "+str(l.born),right,12)
			if l.parent!=null: label("Descended from "+model.lineage(l.parent).name,right,12,true)
	else:
		for entry in model.s.log:
			label("GENERATION "+str(entry.turn),right,11,true)
			label(entry.text,right,13)
func refresh_research_buttons(node: Node) -> void:
	if node is Button and node.get_meta("callback_method","")=="perform":
		var args=node.get_meta("callback_args",[])
		if args.size()==2 and args[0]=="research":
			var reason=model.research_reason(args[1].id)
			node.disabled=not reason.is_empty() or model.s.status!="playing"
			node.tooltip_text=reason
	for child in node.get_children(): refresh_research_buttons(child)
func cost_text(cost: Dictionary) -> String:
	var parts=PackedStringArray()
	for key in cost: parts.append(str(int(cost[key]))+" "+key)
	return " · ".join(parts)
func dialog(title: String, locked := false) -> VBoxContainer:
	close_modal()
	modal=Window.new()
	modal.title=title
	modal.size=Vector2i(580,460)
	modal.transient=true
	modal.exclusive=true
	add_child(modal)
	if not locked: modal.close_requested.connect(close_modal)
	var margin=MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,24)
	modal.add_child(margin)
	var scroll=ScrollContainer.new()
	margin.add_child(scroll)
	var box=VBoxContainer.new()
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation",15)
	scroll.add_child(box)
	label(title,box,26)
	modal.popup_centered()
	return box
func close_modal() -> void:
	if is_instance_valid(modal):
		modal.hide()
		modal.queue_free()
	modal=null
func branch_dialog() -> void:
	var box=dialog("Give this colony a different future")
	label("Other colonies preserve the ancestral lineage. Cost: 16 insight · 12 material · 10 energy.",box)
	var metabolism=OptionButton.new()
	var mets=model.data.metabolisms.filter(func(m): return m.requires==null or model.has_tech(m.requires))
	for m in mets: metabolism.add_item(m.name)
	box.add_child(metabolism)
	var specialization=OptionButton.new()
	for t in model.data.traits: specialization.add_item(t.name+" · "+t.text)
	specialization.select(4)
	box.add_child(specialization)
	button("Branch this colony",box,func(): perform("branch",{"metabolism":mets[metabolism.selected].id,"trait":model.data.traits[specialization.selected].id}))
func source_dialog(action: String) -> void:
	var box=dialog("Choose the founding lineage")
	var cost=model.launch_cost() if action=="launch" else model.colonize_cost()
	label("Cost: "+cost_text(cost)+". The colony inherits its source lineage.",box)
	var source=OptionButton.new()
	var sources=model.s.lineages.filter(func(l): return model.s.colonies.any(func(c): return c.lineage==l.id and (action=="launch" or c.population>=12)))
	for l in sources: source.add_item(l.name+" · "+model.find(model.data.metabolisms,l.metabolism).name)
	box.add_child(source)
	button("Launch ark" if action=="launch" else "Establish colony",box,func(): perform(action,{"lineage":sources[source.selected].id}),sources.is_empty())
func check_modal() -> void:
	if model.s.pendingEvent!=null and model.s.status=="playing":
		var event=model.find(model.data.events,model.s.pendingEvent)
		var box=dialog(event.name,true)
		label(event.text,box)
		for choice in event.choices:
			var cost=model.event_cost(choice.cost)
			button(choice.name+"\n"+choice.text+("\nActual cost: "+cost_text(cost) if not cost.is_empty() else ""),box,resolve_event.bind(choice.id),not model.afford(cost))
	elif model.s.status!="playing" and history_status!=model.s.status:
		history_status=model.s.status
		var won=model.s.status=="won"
		var box=dialog("Life has more than one home." if won else "The last boundary gives way.")
		label("Your story spans %d generations, %d living lineages, and %d other worlds." %[model.s.turn,model.diversity(),model.offworlds().size()],box,18)
		label("Your chronicle records the decisions, adaptations, losses, and new beginnings.",box)
		button("Review the chronicle",box,func(): active_tab=2;close_modal();render_game())
		button("Return to the universe menu",box,show_menu)
func resolve_event(id: String) -> void:
	if not model.resolve(id): status.text=model.error; return
	close_modal()
	save_game()
	render_game()
	check_modal()

func set_scope(index: int) -> void:
	if last_scope==index: return
	last_scope=index
	visuals.show_scope(index)
func tint_planet(w: Dictionary) -> void:
	if last_scope!=3 or not is_instance_valid(visuals.rotating): return
	var mat=visuals.rotating.material_override
	if mat is ShaderMaterial:
		mat.set_shader_parameter("ocean_color",Color(w.sea))
		mat.set_shader_parameter("rock_color",Color(w.land))
func update_visuals() -> void:
	var index=[4,4,4,3,2][int(model.s.stage)]
	if model.s.stage==4 and not star_view: index=3
	set_scope(index)
	tint_planet(model.world())
	visuals.connect_campaign(model)
	if index==5 and is_instance_valid(visuals.rotating):
		var c=model.colony(model.s.selected)
		if not c.is_empty():
			var mat=visuals.rotating.material_override
			mat.albedo_color=Color(model.find(model.data.traits,model.lineage(c.lineage).trait).color,0.2)
func export_dialog() -> void:
	if model.s.is_empty(): return
	open_file_dialog(FileDialog.FILE_MODE_SAVE_FILE)
	file_dialog.current_file="luca-universe-generation-%d.json" %model.s.turn
	file_dialog.file_selected.connect(func(path):
		var output=FileAccess.open(path,FileAccess.WRITE)
		if output==null: status.text="Could not write the exported save."; return
		output.store_string(model.serialize())
		output.close()
		status.text="Exported universe to "+path)
func import_dialog() -> void:
	open_file_dialog(FileDialog.FILE_MODE_OPEN_FILE)
	file_dialog.file_selected.connect(confirm_import)
func open_file_dialog(mode: FileDialog.FileMode) -> void:
	if is_instance_valid(file_dialog): file_dialog.queue_free()
	file_dialog=FileDialog.new()
	file_dialog.access=FileDialog.ACCESS_FILESYSTEM
	file_dialog.file_mode=mode
	file_dialog.filters=PackedStringArray(["*.json ; LUCA universe saves"])
	file_dialog.title="Export universe" if mode==FileDialog.FILE_MODE_SAVE_FILE else "Import native or browser universe"
	file_dialog.size=Vector2i(850,580)
	add_child(file_dialog)
	file_dialog.popup_centered()
func confirm_import(path: String) -> void:
	var input=FileAccess.open(path,FileAccess.READ)
	if input==null or input.get_length()>500000:
		status.text="Could not read save, or file is larger than 500 KB."
		return
	var verifier=Model.new()
	if not verifier.deserialize(input.get_as_text()): status.text=verifier.error; return
	var box=dialog("Restore this universe?")
	label("%s · generation %d · %s. This replaces the current native save." %[verifier.world().name,verifier.s.turn,verifier.data.stages[int(verifier.s.stage)].name],box)
	button("Load universe",box,func(): model.s=verifier.s;playing=true;star_view=model.s.stage==4;history_status="";close_modal();save_game();render_game();check_modal())
	button("Cancel",box,close_modal)
func settings_dialog() -> void:
	var box=dialog("Graphics and audio")
	label("Renderer: "+RenderingServer.get_current_rendering_method()+"\nFor older graphics hardware, use the included Compatibility launcher.",box)
	var chooser=OptionButton.new()
	var modes=["Low","Balanced","High"]
	for text in modes: chooser.add_item(text)
	chooser.select(modes.find(quality))
	box.add_child(chooser)
	chooser.item_selected.connect(func(i): quality=modes[i]; apply_quality(); write_settings())
	var motion=CheckButton.new()
	motion.text="Reduce ambient motion"
	motion.button_pressed=reduced_motion
	box.add_child(motion)
	motion.toggled.connect(func(value): reduced_motion=value; write_settings())
	var sound=CheckButton.new()
	sound.text="Ambient sound"
	sound.button_pressed=music_enabled
	box.add_child(sound)
	sound.toggled.connect(func(value): music_enabled=value; update_audio(); write_settings())
	button("Open save folder",box,func(): OS.shell_open(ProjectSettings.globalize_path("user://")))
	button("Done",box,close_modal)
func apply_quality() -> void:
	var low=quality=="Low"
	get_viewport().scaling_3d_scale=0.65 if low else (0.85 if quality=="Balanced" else 1.0)
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X
	if is_instance_valid(visuals):
		visuals.low_quality=low
		if is_instance_valid(visuals.living): visuals.living.set_low_quality(low)
func read_settings() -> void:
	if not FileAccess.file_exists(settings_path): return
	var saved=JSON.parse_string(FileAccess.get_file_as_string(settings_path))
	if not (saved is Dictionary): return
	if saved.get("quality") in ["Low","Balanced","High"]: quality=saved.quality
	reduced_motion=saved.get("motion",false)==true
	music_enabled=saved.get("music",false)==true
func write_settings() -> void:
	var output=FileAccess.open(settings_path,FileAccess.WRITE)
	if output!=null:
		output.store_string(JSON.stringify({"quality":quality,"motion":reduced_motion,"music":music_enabled}))
		output.close()
func update_audio() -> void:
	if not music_enabled:
		if is_instance_valid(audio): audio.stop()
		return
	if not is_instance_valid(audio):
		audio=AudioStreamPlayer.new()
		add_child(audio)
		var stream=AudioStreamWAV.new()
		stream.format=AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate=22050
		stream.stereo=false
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		stream.loop_end=22050*4
		var samples=PackedByteArray()
		samples.resize(22050*4*2)
		for i in 22050*4:
			var t=float(i)/22050.0
			var sample=(sin(TAU*55*t)+sin(TAU*82.5*t)*0.45+sin(TAU*110*t)*0.2)*0.08
			samples.encode_s16(i*2,int(sample*32767))
		stream.data=samples
		audio.stream=stream
	audio.play()
func guide() -> void:
	var box=dialog("Field guide")
	label("Select a habitat, then choose an action. Every action advances a generation. Selecting a habitat, reading, changing priority, and watching life are free.",box)
	label("Study earns insight for adaptations. Harvest gains energy/material but consumes nutrients. Repair restores 30 integrity; restoration adds 35 nutrients and 8 climate stability. Colonization copies its source lineage. Branching changes one colony while its relatives preserve the ancestor.",box)
	label("Chemical specialists prefer vents; oxygenic phototrophs prefer light; detritivores recycle nutrients. Above 45 oxygen, chemical specialists need oxidative defenses. Depleted habitats harm growth and climate. Repair priority protects integrity.",box)
	label("Living ecosystems add rival microbes, grazers, and mutualists. Rivals consume nutrients; grazers suppress rivals but also feed on colonies; mutualists recycle leftovers. Protection reduces grazing temporarily; armor and movement reduce its damage. Establish mutualists for ongoing support, or recycle leftovers for nutrients and material. These actions each cost a generation.",box)
	label("Complete the objectives to advance through all five epochs. Win by sustaining three offworld colonies for five generations, preserving three lineages and a home colony. Losing all colonies and arks ends the story.",box)
	label("The vent scenario is an origin-of-life hypothesis. Units and timescales are game abstractions; seed arks are speculative. LUCA is not the first protocell.",box)
	label("Space: next generation. F11: fullscreen. Escape: close a dialog. Native saves happen after every action; Classic version-1 saves transfer to/from the browser. Living ecosystem saves use native version 2; the old browser game cannot load them.",box)
	button("Return to the living world",box,close_modal)
func start_prologue() -> void:
	layout_key=""
	preview=true
	preview_time=0
	clear(screen)
	header()
	var space=Control.new()
	space.size_flags_vertical=Control.SIZE_EXPAND_FILL
	space.mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen.add_child(space)
	status=label("A universe of possible beginnings.",screen,28)
	button("Choose a world and begin →",screen,show_menu)
	set_scope(0)
func _process(delta: float) -> void:
	visuals.set_motion_enabled(not reduced_motion)
	if preview:
		preview_time+=delta
		var index=mini(5,int(preview_time/7))
		set_scope(index)
		status.text=Visuals.SCOPES[index]+" / "+["A universe of possibilities.","Gravity gathers light.","A world in a temperate orbit.","Rock, water, atmosphere.","Energy crosses a mineral boundary.","A pattern begins to persist."][index]
	if benchmark and not graphics_preparing: sample_benchmark(delta)
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_F11:
			var mode=DisplayServer.window_get_mode()
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if mode==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif event.keycode==KEY_ESCAPE and observing:
			render_game()
		elif event.keycode==KEY_SPACE and observing:
			reduced_motion=not reduced_motion
			write_settings()
		elif event.keycode==KEY_ESCAPE and is_instance_valid(modal):
			if playing and model.s.pendingEvent!=null: return
			close_modal()
		elif event.keycode==KEY_SPACE and playing and not is_instance_valid(modal):
			if get_viewport().gui_get_focus_owner() is LineEdit: return
			perform("wait")
func sample_benchmark(_delta: float) -> void:
	var now=Time.get_ticks_usec()
	var wall_ms=float(now-bench_previous_us)/1000.0 if bench_previous_us>0 else 0.0
	bench_previous_us=now
	bench_frames+=1
	var duration=Time.get_ticks_msec()-bench_started
	if duration>1000 and wall_ms>0: bench_deltas.append(wall_ms)
	if duration<4000: return
	bench_deltas.sort()
	var total=0.0
	for value in bench_deltas: total+=value
	bench_samples.append({"scope":Visuals.SCOPES[bench_scope],"frames":bench_deltas.size(),"average_fps":1000.0/(total/maxi(1,bench_deltas.size())),"p95_frame_ms":bench_deltas[mini(bench_deltas.size()-1,int(bench_deltas.size()*0.95))] if not bench_deltas.is_empty() else 0.0,"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)})
	bench_scope+=1
	if bench_scope<6:
		set_scope(bench_scope)
		bench_deltas.clear()
		bench_started=Time.get_ticks_msec()
		return
	var report={"engine":Engine.get_version_info().string,"platform":OS.get_name(),"cpu":OS.get_processor_name(),"gpu":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),"display_server":DisplayServer.get_name(),"resolution":get_viewport().get_visible_rect().size,"fps_cap":Engine.max_fps,"quality":quality,"samples":bench_samples,"note":"Wall-clock frame intervals after one-second per-scene warm-up. Short capped samples, not a full gameplay soak or GPU timings."}
	var path="user://benchmark.json"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--benchmark-output="): path=arg.trim_prefix("--benchmark-output=")
	var output=FileAccess.open(path,FileAccess.WRITE)
	if output!=null:
		output.store_string(JSON.stringify(report,"  "))
		output.close()
	print("BENCHMARK ",JSON.stringify(report))
	get_tree().quit()

func capture_views(prefix: String) -> void:
	if graphics_preparing: await graphics_ready
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(prefix+"-menu.png")
	model.create()
	playing=true
	model.act("research",{"id":"catalysis"})
	model.act("study")
	model.act("research",{"id":"membrane"})
	render_game()
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(prefix+"-campaign.png")
	model.s.stage=2
	model.s.tech=["membrane","pumps","armor","motility","multicell","symbiosis"]
	model.s.colonies[0].population=38
	model.s.lineages[0].trait="heat"
	model.s.ecology.sites[0].predators=10
	model.s.ecology.sites[0].mutualists=28
	observe_life()
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(prefix+"-ecosystem.png")
	print("CAPTURE saved menu, campaign and living ecosystem screenshots")
	get_tree().quit()

func build_ecology_controls(parent: Node) -> void:
	var e=Ecology.habitat(model,model.s.selected)
	if e.is_empty():
		label("Classic campaign: original ecology rules preserved.",parent,12,true)
		if model.s.status=="playing": button("Enable living ecosystem",parent,enable_ecology_dialog)
		return
	label("LOCAL FOOD WEB",parent,12,true)
	tracked_label("food_web","Rival microbes %.0f · Grazers %.0f\nMutualists %.0f · Organic leftovers %.0f" %[e.rivals,e.predators,e.mutualists,e.detritus],parent,13)
	var c=model.colony(model.s.selected)
	if c.is_empty(): return
	var modifier=Ecology.modifiers(model,c)
	tracked_label("pressures","Competition: −%.0f%% yield\nGrazer pressure: %.2f integrity / gen\nMutualist support: +%.2f integrity / gen" %[maxf(0,1-modifier["yield"])*100,modifier.grazing,modifier.support*0.7],parent,12,true)
	bindings.wards=tracked_label("wards","Colony protection: %d generations" %e.wards,parent,12,true)
	bindings.wards.visible=e.wards>0
	var blocked=model.s.status!="playing" or model.s.pendingEvent!=null
	button("Protect colony · 8 energy / 8 material",parent,perform.bind("protect"),blocked or not model.afford({"energy":8,"material":8}))
	button("Establish mutualists · 12 material / 8 insight",parent,perform.bind("cooperate"),blocked or model.s.stage<1 or not model.afford({"material":12,"insight":8}))
	button("Recycle leftovers · 6 energy",parent,perform.bind("recycle"),blocked or e.detritus<8 or not model.afford({"energy":6}))
	button("Limit rival microbes · 10 energy",parent,perform.bind("limit_rivals"),blocked or not model.afford({"energy":10}))
	bindings.ecology_note=tracked_label("ecology_note",model.s.ecology.last[0] if not model.s.ecology.last.is_empty() else "",parent,12,true)
	bindings.ecology_note.visible=not model.s.ecology.last.is_empty()
func enable_ecology_dialog() -> void:
	var box=dialog("Let a living community emerge?")
	label("This adds rival microbes, grazers, and mutualists to this classic save. Future saves use native format 2, which the old browser version cannot load. Export a backup first if you want to preserve the classic path.",box)
	button("Enable ecosystem",box,func(): model.s.version=2;model.s.ecology=Ecology.seed_state(model);close_modal();save_game();render_game())
	button("Keep classic rules",box,close_modal)
func observe_life() -> void:
	layout_key=""
	observing=true
	preview=false
	clear(screen)
	header()
	set_scope(4)
	visuals.connect_campaign(model)
	visuals.camera.position=Vector3(0,1.25,6.5)
	visuals.camera.look_at(Vector3(0,1.0,0))
	var c=model.colony(model.s.selected)
	if c.is_empty() and not model.s.colonies.is_empty(): c=model.s.colonies[0]
	if c.is_empty(): render_game(); return
	label(model.site(c.site).name+" / THE LIVING HABITAT",screen,28)
	label("A representative sample. The ecology advances only when you choose a campaign action.",screen,14,true)
	var l=model.lineage(c.lineage)
	label(l.name+" · "+model.find(model.data.traits,l.trait).name+" · "+model.find(model.data.metabolisms,l.metabolism).name,screen,17)
	var space=Control.new()
	space.mouse_filter=Control.MOUSE_FILTER_IGNORE
	space.size_flags_vertical=Control.SIZE_EXPAND_FILL
	screen.add_child(space)
	var legend_panel=PanelContainer.new()
	screen.add_child(legend_panel)
	var legend=HBoxContainer.new()
	legend_panel.add_child(legend)
	label("◯ Your lineage: inherited color\nBlue: rival microbes · Coral: grazers\nViolet: mutualists · Gold: nutrients",legend,15,true)
	label("Visible adaptations\nMembrane: thicker boundary · Pumps: cyan transport sites\nArmor: protective spines · Movement: beating flagella\nCooperation: joined bodies · Photosynthesis: green pigment",legend,13,true)
	var row=HBoxContainer.new()
	screen.add_child(row)
	button("Orbit left",row,func(): orbit_habitat(-0.3))
	button("Orbit right",row,func(): orbit_habitat(0.3))
	button("Pause / resume animation",row,func(): reduced_motion=not reduced_motion;write_settings())
	button("Return to campaign",row,render_game)
	status=label("Warm plumes trace chemical flow. Food particles thin as nutrients fall. Oxygen changes the water's haze.",screen,13,true)
func orbit_habitat(angle: float) -> void:
	visuals.camera.position=visuals.camera.position.rotated(Vector3.UP,angle)
	visuals.camera.look_at(Vector3(0,1.0,0))


func prepare_graphics() -> void:
	var began=Time.get_ticks_usec()
	var restore_scope=last_scope
	var overlay=CanvasLayer.new()
	overlay.layer=100
	add_child(overlay)
	var backdrop=ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color=Color("07161b")
	overlay.add_child(backdrop)
	var center=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(center)
	var progress=Label.new()
	progress.add_theme_font_size_override("font_size",23)
	center.add_child(progress)
	for index in 6:
		progress.text="Preparing "+Visuals.SCOPES[index].to_lower()+"…  "+str(index+1)+" / 6"
		set_scope(index)
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
	set_scope(restore_scope)
	overlay.queue_free()
	graphics_warmup_ms=float(Time.get_ticks_usec()-began)/1000.0
	graphics_preparing=false
	if benchmark:
		bench_started=Time.get_ticks_msec()
		bench_previous_us=Time.get_ticks_usec()
	graphics_ready.emit()


func tracked_label(key: String,text: String,parent: Node,size := 15,muted := false) -> Label:
	var item=label(text,parent,size,muted)
	bindings[key]=item
	return item
func text_binding(key: String,text: String) -> void:
	var item=bindings.get(key)
	if is_instance_valid(item) and item.text!=text: item.text=text
func refresh_campaign() -> void:
	var s=model.s
	var f=model.forecast()
	for key in ["energy","material","insight"]:
		text_binding("resource_"+key,"%s   %d    (%+.1f / gen)" %[key.to_upper(),s.resources[key],f[key]])
	text_binding("generation","%s  /  GENERATION %03d" %[model.world().name,s.turn])
	var goals=model.goals()
	var stage=model.data.stages[int(s.stage)]
	for i in goals.size(): bindings.goals[i].text=("✓  " if goals[i] else "○  ")+stage.goals[i]
	bindings.ascend.visible=model.ready()
	bindings.policy.select(["balanced","growth","conserve","study"].find(s.policy))
	text_binding("climate","Climate stability   %d%%\nEnvironmental oxygen   %d%%" %[s.stability,s.oxygen])
	text_binding("population","Population %d · Living lineages %d" %[model.population(),model.diversity()])
	var until=maxi(0,s.eventAt-s.turn)
	text_binding("outlook",(model.find(model.data.events,s.nextEvent).name if model.has_tech("sensing") else "Environmental change")+" in "+str(until)+" generations.")
	for id in bindings.nodes:
		var n=model.site(id)
		var c=model.colony(id)
		var title=n.name
		if not c.is_empty(): title+="\n%d organisms · %d%% integrity" %[c.population,c.health]
		elif n.stage>s.stage: title+=" · epoch "+str(int(n.stage)+1)
		else:
			for mission in s.missions:
				if mission.site==n.id: title+=" · arrives in "+str(mission.remaining)
		bindings.nodes[id].text=title
		bindings.nodes[id].modulate=Color("b8edce") if id==s.selected else Color.WHITE
	var n=model.site(s.selected)
	var c=model.colony(s.selected)
	text_binding("site",n.name+"  /  "+n.kind.to_upper())
	text_binding("nutrients","Nutrients %d%% · Chemical gradient %.1f× · Light %.1f×" %[n.nutrients,n.gradient,n.light])
	if not c.is_empty():
		var l=model.lineage(c.lineage)
		text_binding("lineage",l.name+" · "+model.find(model.data.metabolisms,l.metabolism).name+" · "+model.find(model.data.traits,l.trait).name)
	var e=Ecology.habitat(model,s.selected)
	if not e.is_empty():
		text_binding("food_web","Rival microbes %.0f · Grazers %.0f\nMutualists %.0f · Organic leftovers %.0f" %[e.rivals,e.predators,e.mutualists,e.detritus])
		if not c.is_empty():
			var modifier=Ecology.modifiers(model,c)
			text_binding("pressures","Competition: −%.0f%% yield\nGrazer pressure: %.2f integrity / gen\nMutualist support: +%.2f integrity / gen" %[maxf(0,1-modifier["yield"])*100,modifier.grazing,modifier.support*0.7])
			text_binding("wards","Colony protection: %d generations" %e.wards)
			bindings.wards.visible=e.wards>0
			text_binding("ecology_note",s.ecology.last[0] if not s.ecology.last.is_empty() else "")
			bindings.ecology_note.visible=not s.ecology.last.is_empty()
	refresh_action_buttons(content,c,n,e)
	status.text=store.message
	update_visuals()
func refresh_action_buttons(node: Node,c: Dictionary,n: Dictionary,e: Dictionary) -> void:
	if node is Button:
		var method=node.get_meta("callback_method","")
		var args=node.get_meta("callback_args",[])
		var blocked=model.s.status!="playing" or model.s.pendingEvent!=null
		if method=="perform" and not args.is_empty():
			var enabled=true
			match args[0]:
				"harvest": enabled=not c.is_empty() and n.nutrients>=15
				"repair": enabled=not c.is_empty() and model.afford({"energy":10,"material":8})
				"restore": enabled=not c.is_empty() and model.afford({"energy":12,"material":10})
				"protect": enabled=not c.is_empty() and not e.is_empty() and model.afford({"energy":8,"material":8})
				"cooperate": enabled=not c.is_empty() and not e.is_empty() and model.s.stage>=1 and model.afford({"material":12,"insight":8})
				"recycle": enabled=not c.is_empty() and not e.is_empty() and e.detritus>=8 and model.afford({"energy":6})
				"limit_rivals": enabled=not c.is_empty() and not e.is_empty() and model.afford({"energy":10})
				"research":
					var reason=model.research_reason(args[1].id)
					enabled=reason.is_empty()
					node.tooltip_text=reason
			node.disabled=blocked or not enabled
		elif method=="branch_dialog": node.disabled=blocked or c.is_empty() or not model.has_tech("heredity") or not model.afford({"energy":10,"material":12,"insight":16})
		elif method=="source_dialog":
			var enabled=c.is_empty() and n.stage<=model.s.stage and model.s.stage>=1
			if args[0]=="launch": enabled=enabled and model.has_tech("arks") and not model.s.missions.any(func(m): return m.site==n.id) and model.afford(model.launch_cost())
			else: enabled=enabled and model.afford(model.colonize_cost())
			node.disabled=blocked or not enabled
	for child in node.get_children(): refresh_action_buttons(child,c,n,e)
