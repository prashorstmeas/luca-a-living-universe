extends Node3D
## Shared native 3D visuals used by the campaign and scene-preview tests.

const LivingView = preload("res://scripts/living_ecosystem.gd")
const Campaign = preload("res://scripts/campaign_model.gd")
var living: Node3D
var low_quality := false
var motion_enabled := true
var scene_cache: Dictionary={}
var sphere_cache: Dictionary={}
var material_cache: Dictionary={}
const SCOPES = ["Universe", "Galaxy", "Star system", "Ocean planet", "Hydrothermal vent", "Protocell"]
@export var preview_ui_enabled := true
var background_environment: Environment
var scene_root: Node3D
var camera: Camera3D
var description: Label
var rotating: Node3D
var elapsed := 0.0
var scope_index := 3
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 687415
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("030912")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("40647b")
	settings.ambient_light_energy = 0.25
	settings.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	background_environment = settings
	environment.environment = settings
	add_child(environment)
	camera = Camera3D.new()
	camera.position = Vector3(0, 1.2, 9)
	add_child(camera)
	camera.look_at(Vector3.ZERO)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-25, -35, 0)
	sun.light_color = Color("fff1d8")
	sun.light_energy = 1.8
	add_child(sun)
	if preview_ui_enabled:
		_build_interface()
	show_scope(3)

func _build_interface() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 35)
	margin.add_theme_constant_override("margin_top", 25)
	margin.add_theme_constant_override("margin_right", 35)
	margin.add_theme_constant_override("margin_bottom", 25)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(margin)
	var layout := VBoxContainer.new()
	margin.add_child(layout)
	var title := Label.new()
	title.text = "L U C A   /   A LIVING UNIVERSE"
	title.add_theme_font_size_override("font_size", 24)
	layout.add_child(title)
	var renderer := Label.new()
	renderer.text = "NATIVE DESKTOP · GODOT " + Engine.get_version_info().string + " · " + RenderingServer.get_current_rendering_method().to_upper()
	renderer.add_theme_color_override("font_color", Color("9bbeb0"))
	layout.add_child(renderer)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(spacer)
	description = Label.new()
	description.add_theme_font_size_override("font_size", 18)
	layout.add_child(description)
	var notice := Label.new()
	notice.text = "Native 3D scene preview · Press 1–6 to change scale."
	notice.add_theme_color_override("font_color", Color("9bbeb0"))
	layout.add_child(notice)
	var buttons := HFlowContainer.new()
	layout.add_child(buttons)
	for i in SCOPES.size():
		var button := Button.new()
		button.text = str(i + 1) + " / " + SCOPES[i]
		button.custom_minimum_size = Vector2(165, 40)
		button.pressed.connect(show_scope.bind(i))
		buttons.add_child(button)

func material(color: Color, emissive := false) -> StandardMaterial3D:
	var cache_key=str(color)+str(emissive)
	if material_cache.has(cache_key): return material_cache[cache_key]
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.7
	if emissive:
		result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		result.emission_enabled = true
		result.emission = color
	material_cache[cache_key]=result
	return result

func sphere(radius: float, color: Color, position_3d: Vector3, emissive := false) -> MeshInstance3D:
	var object := MeshInstance3D.new()
	var mesh: SphereMesh=sphere_cache.get(radius)
	if mesh==null:
		mesh=SphereMesh.new()
		mesh.radius = radius
		mesh.height = radius * 2
		mesh.radial_segments = 48
		mesh.rings = 24
		sphere_cache[radius]=mesh
	object.mesh = mesh
	object.material_override = material(color, emissive)
	object.position = position_3d
	scene_root.add_child(object)
	return object

func starfield(count: int, galaxy := false) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.025 if galaxy else 0.035
	mesh.height = mesh.radius * 2
	mesh.radial_segments = 6
	mesh.rings = 3
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_colors = true
	instances.mesh = mesh
	instances.instance_count = count
	for i in count:
		var p: Vector3
		if galaxy:
			var r := sqrt(rng.randf()) * 4.4
			var angle := r * 1.5 + float(i % 3) * TAU / 3.0 + rng.randfn() * 0.19
			p = Vector3(cos(angle) * r, rng.randfn() * 0.15, sin(angle) * r)
		else:
			p = Vector3(rng.randf_range(-25, 25), rng.randf_range(-15, 15), rng.randf_range(-28, -5))
		var scale_value := rng.randf_range(0.5, 1.7)
		instances.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale_value), p))
		instances.set_instance_color(i, Color("ffe2ae").lerp(Color("9fd5ee"), rng.randf()))
	var stars := MultiMeshInstance3D.new()
	stars.multimesh = instances
	var star_material := material(Color.WHITE, true)
	star_material.vertex_color_use_as_albedo = true
	stars.material_override = star_material
	scene_root.add_child(stars)
	if galaxy:
		stars.rotation_degrees.x = 28
		rotating = stars

func orbit(radius: float) -> void:
	var path := ImmediateMesh.new()
	path.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, material(Color("3f685d"), true))
	for i in 129:
		var angle := float(i) / 128 * TAU
		path.surface_add_vertex(Vector3(cos(angle) * radius, 0, sin(angle) * radius))
	path.surface_end()
	var node := MeshInstance3D.new()
	node.mesh = path
	scene_root.add_child(node)

func show_scope(index: int) -> void:
	if is_instance_valid(scene_root):
		scene_root.visible=false
		scene_root.process_mode=Node.PROCESS_MODE_DISABLED
	scope_index=index
	rotating=null
	living=null
	background_environment.fog_enabled=false
	background_environment.background_color=Color("03131e") if index>=4 else Color("030912")
	if scene_cache.has(index):
		var cached=scene_cache[index]
		scene_root=cached.root
		rotating=cached.rotating
		living=cached.living
		camera.transform=cached.camera
		scene_root.visible=true
		scene_root.process_mode=Node.PROCESS_MODE_INHERIT
		_apply_motion()
		if is_instance_valid(living): living.set_low_quality(low_quality)
		_update_description(index)
		return
	scene_root=Node3D.new()
	add_child(scene_root)
	rng.seed = 687415
	if index < 4:
		starfield(700)
	background_environment.background_color = Color("03131e") if index >= 4 else Color("030912")
	camera.position = Vector3(0, 1.2, 9)
	camera.look_at(Vector3.ZERO)
	_update_description(index)
	var vent_origins: Array=[]
	match index:
		0:
			starfield(2400)
		1:
			starfield(3500, true)
			sphere(0.25, Color("ffe6be"), Vector3.ZERO, true)
			camera.position = Vector3(0, 4.7, 7)
			camera.look_at(Vector3.ZERO)
		2:
			sphere(0.55, Color("ffe3a8"), Vector3.ZERO, true)
			for i in 5:
				var r := 1.2 + i * 0.65
				orbit(r)
				sphere(0.12 + i * 0.025, Color("7cafa9") if i == 2 else Color("b09a80"), Vector3(cos(i * 2.4) * r, 0, sin(i * 2.4) * r))
			camera.position = Vector3(0, 5, 7)
			camera.look_at(Vector3.ZERO)
		3:
			var planet := sphere(2.5, Color.WHITE, Vector3.ZERO)
			var shader_material := ShaderMaterial.new()
			shader_material.shader = preload("res://shaders/ocean.gdshader")
			planet.material_override = shader_material
			rotating = planet
		4:
			var floor_mesh := MeshInstance3D.new()
			var floor_shape := PlaneMesh.new()
			floor_shape.size = Vector2(40,40)
			floor_mesh.mesh = floor_shape
			var floor_material=ShaderMaterial.new()
			floor_material.shader=preload("res://shaders/mineral.gdshader")
			floor_material.set_shader_parameter("mineral_color",Color("14313a"))
			floor_mesh.material_override = floor_material
			floor_mesh.position.y = -2
			scene_root.add_child(floor_mesh)
			for i in 7:
				var chimney := MeshInstance3D.new()
				var cylinder := CylinderMesh.new()
				cylinder.top_radius = rng.randf_range(0.15, 0.3)
				cylinder.bottom_radius = rng.randf_range(0.4, 0.8)
				cylinder.height = rng.randf_range(1.5, 3.6)
				chimney.mesh = cylinder
				var rock_material=ShaderMaterial.new()
				rock_material.shader=preload("res://shaders/mineral.gdshader")
				rock_material.set_shader_parameter("mineral_color",Color("426359"))
				rock_material.set_shader_parameter("chimney",1.0)
				chimney.material_override = rock_material
				chimney.position = Vector3((i - 3) * 1.1, -1.75 + cylinder.height / 2, sin(i * 3.0))
				scene_root.add_child(chimney)
				vent_origins.append(chimney.position+Vector3(0,cylinder.height/2.0,0))
		5:
			var cell := sphere(1.8, Color("43877a"), Vector3.ZERO)
			rotating = cell
			var membrane := material(Color(0.34, 0.8, 0.67, 0.18))
			membrane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			membrane.cull_mode = BaseMaterial3D.CULL_DISABLED
			cell.material_override = membrane
			for i in 40:
				var p := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized() * rng.randf_range(0.2, 1.4)
				sphere(0.065, Color("d4d99b"), p)

	if index==4:
		living=LivingView.new()
		scene_root.add_child(living)
		var demo=Campaign.new()
		demo.create({"seed":"native-render-fixture"})
		demo.s.stage=2
		demo.s.tech=["membrane","pumps","armor","motility","multicell","symbiosis"]
		demo.s.colonies[0].population=40
		demo.s.ecology.sites[0].predators=8
		demo.s.ecology.sites[0].mutualists=24
		living.plume_origins=vent_origins
		living.configure(demo)
		living.set_low_quality(low_quality)

	scene_cache[index]={"root":scene_root,"rotating":rotating,"living":living,"camera":camera.transform}
	_apply_motion()

func _update_description(index: int) -> void:
	if is_instance_valid(description):
		description.text = SCOPES[index].to_upper() + "   /   " + ["A universe of possible beginnings.", "Gravity gathers islands of light.", "A world within a temperate orbit.", "Rock, water, atmosphere, and possibility.", "Chemical energy beneath an ancient ocean.", "A fragile boundary around a persistent pattern."][index]


func connect_campaign(model: RefCounted) -> void:
	if is_instance_valid(living):
		living.configure(model)
		living.set_low_quality(low_quality)
		background_environment.fog_enabled=true
		background_environment.fog_light_color=Color("194b58").lerp(Color("72b1ab"),model.s.oxygen/140.0)
		background_environment.fog_density=0.012+model.s.oxygen*0.00025
		if model.s.pendingEvent=="heat": living.flow_strength*=1.5

func set_motion_enabled(enabled: bool) -> void:
	if motion_enabled==enabled: return
	motion_enabled=enabled
	_apply_motion()
func _apply_motion() -> void:
	set_process(motion_enabled)
	if is_instance_valid(living): living.set_motion(motion_enabled)
	if is_instance_valid(rotating) and rotating.material_override is ShaderMaterial:
		rotating.material_override.set_shader_parameter("motion_enabled",1.0 if motion_enabled else 0.0)


func _process(delta: float) -> void:
	elapsed += delta
	if is_instance_valid(rotating):
		rotating.rotate_y(delta * 0.055)

func _unhandled_key_input(event: InputEvent) -> void:
	if not preview_ui_enabled:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_6:
			show_scope(event.keycode - KEY_1)
