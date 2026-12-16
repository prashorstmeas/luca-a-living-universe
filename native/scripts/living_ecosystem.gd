class_name LivingEcosystemView
extends Node3D
## Representative agents illustrate turn state; they never mutate campaign resources.
const Ecology=preload("res://scripts/ecology.gd")
const MembraneShader=preload("res://shaders/membrane.gdshader")
var agents: Array=[]
var agent_pool: Dictionary={}
var pooled_agents := 0
const MAX_POOLED_AGENTS = 128
var agents_constructed := 0
var particles: MultiMeshInstance3D
var food: MultiMeshInstance3D
var food_positions: Array=[]
var plume_origins: Array=[]
var state: Dictionary={}
var population_group: Node3D
var materials: Dictionary={}
var meshes: Dictionary={}
var clock := 0.0
var ai_clock := 0.0
var flowing := 1.0
var nutrient_count := 0
var motion_enabled := true
var low_quality := false
var selected_site := -1
var signature := ""
var rng=RandomNumberGenerator.new()
var flow_strength := 1.0
var nutrient_level := 75.0
var oxygen := 2.0
var stressed := false
var body_scale := 1.0
var latest_turn := -1
var environment: Environment

func _ready() -> void:
	population_group=Node3D.new()
	add_child(population_group)
	particles=make_particles(160,Color("78c7c2"),0.035)
	food=make_particles(56,Color("e6c576"),0.023)
func simple_material(color: Color, glow := false) -> StandardMaterial3D:
	var key=str(color)+str(glow)
	if materials.has(key): return materials[key]
	var result=StandardMaterial3D.new()
	result.albedo_color=color
	result.roughness=0.6
	if glow:
		result.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		result.emission_enabled=true
		result.emission=color*0.45
	materials[key]=result
	return result
func mesh_sphere() -> SphereMesh:
	if meshes.has("sphere"): return meshes.sphere
	var mesh=SphereMesh.new()
	mesh.radius=1.0
	mesh.height=2.0
	mesh.radial_segments=16
	mesh.rings=8
	meshes.sphere=mesh
	return mesh
func part(parent: Node3D,scale_value: Vector3,color: Color,position_value := Vector3.ZERO,glow := false) -> MeshInstance3D:
	var object=MeshInstance3D.new()
	object.mesh=mesh_sphere()
	object.material_override=simple_material(color,glow)
	object.scale=scale_value
	object.position=position_value
	parent.add_child(object)
	return object
func make_particles(count: int,color: Color,radius: float) -> MultiMeshInstance3D:
	var mesh=SphereMesh.new()
	mesh.radius=radius
	mesh.height=radius*2
	mesh.radial_segments=6
	mesh.rings=3
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.mesh=mesh
	batch.instance_count=count
	var object=MultiMeshInstance3D.new()
	object.multimesh=batch
	object.material_override=simple_material(color,true).duplicate()
	object.material_override.vertex_color_use_as_albedo=true
	object.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(object)
	return object
func clear_agents() -> void:
	for a in agents: recycle_agent(a)
	agents.clear()
func recycle_agent(a: Dictionary) -> void:
	if pooled_agents>=MAX_POOLED_AGENTS:
		population_group.remove_child(a.node)
		a.node.queue_free()
		return
	a.node.visible=false
	if not agent_pool.has(a.pool_key): agent_pool[a.pool_key]=[]
	agent_pool[a.pool_key].append(a)
	pooled_agents+=1
func appearance_key(kind: String,l: Dictionary,tech: Array) -> String:
	if kind!="player": return kind
	var flags=""
	for feature in ["membrane","pumps","armor","motility","multicell"]:
		if feature in tech: flags+="/"+feature
	return kind+"/"+l.trait+"/"+l.metabolism+flags
func configure(model: RefCounted) -> void:
	var c=model.colony(model.s.selected)
	if c.is_empty(): c=model.colony(0)
	if c.is_empty() and not model.s.colonies.is_empty(): c=model.s.colonies[0]
	if c.is_empty():
		clear_agents()
		return
	var n=model.site(c.site)
	var l=model.lineage(c.lineage)
	var e=Ecology.habitat(model,c.site)
	var new_signature=str(c.site)+appearance_key("player",l,model.s.tech)
	if signature!=new_signature:
		clear_agents()
		signature=new_signature
		rng.seed=model.seed_hash(model.s.seed+"/visible/"+str(c.site))
	state={"colony":c.duplicate(),"lineage":l.duplicate(),"tech":model.s.tech.duplicate(),"ecology":e.duplicate(),"stage":model.s.stage}
	selected_site=int(c.site)
	nutrient_level=n.nutrients
	oxygen=model.s.oxygen
	flow_strength=n.gradient*(e.get("current",1.0))
	flowing=0.45 if model.s.effects.any(func(effect): return effect.kind=="chemical") else 1.0
	var was_stressed=stressed
	stressed=c.health<40 or (l.metabolism=="chemical" and oxygen>45 and not model.has_tech("oxygen"))
	if was_stressed!=stressed:
		for a in agents:
			if a.kind=="player":
				a.skin.set_shader_parameter("tint",Color("efae8a") if stressed else a.get("color",Color("a5e2c8")))
	body_scale=0.8+minf(0.5,c.population/90.0)
	var counts={"player":clampi(int(c.population/2.5),6,20),"rival":clampi(int(e.get("rivals",16)/3.0),0,16),"grazer":clampi(int(e.get("predators",0)/2.0),0,8),"mutualist":clampi(int(e.get("mutualists",3)/4.0),0,12)}
	if model.s.stage<2: counts.grazer=0
	for kind in counts:
		var current=agents.filter(func(a): return a.kind==kind)
		while current.size()<counts[kind]:
			var a=make_agent(kind,l,model.s.tech)
			agents.append(a)
			current.append(a)
		while current.size()>counts[kind]:
			var a=current.pop_back()
			agents.erase(a)
			recycle_agent(a)
	if latest_turn!=int(model.s.turn):
		for a in agents:
			if a.kind=="player": a.pulse=0.6
	latest_turn=int(model.s.turn)
	update_particles()
	set_motion(motion_enabled)
func make_agent(kind: String,l: Dictionary,tech: Array) -> Dictionary:
	var pool_key=appearance_key(kind,l,tech)
	if agent_pool.has(pool_key) and not agent_pool[pool_key].is_empty():
		var recycled=agent_pool[pool_key].pop_back()
		pooled_agents-=1
		recycled.node.visible=true
		recycled.node.position=Vector3(rng.randf_range(-1.8,1.8),rng.randf_range(0.1,2.0),rng.randf_range(0.3,1.5))
		recycled.node.scale=Vector3.ONE*0.1
		recycled.birth=0.0
		recycled.pulse=0.0
		recycled.cooldown=0.0
		recycled.target=recycled.node.position
		recycled.skin.set_shader_parameter("motion",1.0 if motion_enabled else 0.0)
		recycled.skin.set_shader_parameter("tint",Color("efae8a") if stressed and kind=="player" else recycled.color)
		return recycled
	agents_constructed+=1
	var node=Node3D.new()
	population_group.add_child(node)
	var color=Color("76d5b7")
	var size=Vector3(0.12,0.10,0.17)
	if kind=="player":
		color={"generalist":Color("a5e2c8"),"heat":Color("eba87c"),"efficient":Color("96c6ed"),"fast":Color("e0addd"),"resilient":Color("dfd39b")}[l.trait]
		if l.trait=="fast": size=Vector3(0.08,0.08,0.22)
		if l.trait=="resilient": size=Vector3(0.15,0.13,0.15)
	elif kind=="rival": color=Color("7ca7ce"); size=Vector3(0.10,0.09,0.12)
	elif kind=="grazer": color=Color("ed947e"); size=Vector3(0.18,0.12,0.27)
	else: color=Color("c5a3e9"); size=Vector3(0.065,0.065,0.09)
	var body=part(node,size,color)
	var membrane=part(node,size*1.12,color)
	var skin=ShaderMaterial.new()
	skin.shader=MembraneShader
	skin.set_shader_parameter("tint",Color("efae8a") if stressed and kind=="player" else color)
	skin.set_shader_parameter("motion",1.0 if motion_enabled else 0.0)
	skin.set_shader_parameter("thickness",0.14 if kind!="player" else (0.3 if "membrane" in tech else 0.12))
	membrane.material_override=skin
	membrane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tail: Node3D
	if kind=="player" and "motility" in tech or kind=="grazer":
		tail=Node3D.new()
		node.add_child(tail)
		var line=ImmediateMesh.new()
		line.surface_begin(Mesh.PRIMITIVE_LINE_STRIP,simple_material(color,true))
		for i in 15: line.surface_add_vertex(Vector3(sin(i*0.55)*0.03,0,size.z+float(i)*0.024))
		line.surface_end()
		var ribbon=MeshInstance3D.new()
		ribbon.mesh=line
		tail.add_child(ribbon)
	if kind=="player":
		var pigment=Color("e8c57a") if l.metabolism=="chemical" else (Color("74e497") if l.metabolism=="light" else Color("c7a0e5"))
		for i in 3:
			part(node,Vector3.ONE*0.032,pigment,Vector3((i-1)*0.055,0.085,0),true)
		if "pumps" in tech:
			for i in 4:
				var angle=i*TAU/4.0
				part(node,Vector3.ONE*0.021,Color("80deed"),Vector3(cos(angle)*size.x,0,sin(angle)*size.z),true)
		if "armor" in tech:
			for i in 5:
				var spike=MeshInstance3D.new()
				var cone=meshes.get("armor_cone")
				if cone==null:
					cone=CylinderMesh.new()
					cone.top_radius=0.0
					cone.bottom_radius=0.026
					cone.height=0.08
					cone.radial_segments=5
					meshes.armor_cone=cone
				spike.mesh=cone
				spike.position=Vector3(cos(i*TAU/5)*size.x,0.06,sin(i*TAU/5)*size.z)
				spike.material_override=simple_material(color.lightened(0.3))
				node.add_child(spike)
		if "multicell" in tech:
			part(node,size*0.65,color,Vector3(size.x*1.35,0,0))
			part(node,size*0.65,color,Vector3(-size.x*1.35,0,0))
	if kind=="grazer":
		for side in [-1,1]:
			var jaw=part(node,Vector3(0.035,0.025,0.10),Color("f1c0a1"),Vector3(side*0.09,0,-0.24))
			jaw.rotation.y=side*-0.45
	node.position=Vector3(rng.randf_range(-1.8,1.8),rng.randf_range(0.1,2.0),rng.randf_range(0.3,1.5))
	node.scale=Vector3.ONE*0.1
	return {"node":node,"kind":kind,"color":color,"pool_key":pool_key,"velocity":Vector3(rng.randf_range(-0.3,0.3),0,rng.randf_range(-0.3,0.3)),"phase":rng.randf()*TAU,"tail":tail,"body":body,"skin":skin,"pulse":0.0,"birth":0.0,"cooldown":0.0,"target":node.position,"feeding":false}
func set_motion(enabled: bool) -> void:
	if motion_enabled==enabled: return
	motion_enabled=enabled
	set_process(enabled)
	for a in agents: a.skin.set_shader_parameter("motion",1.0 if enabled else 0.0)
func set_low_quality(enabled: bool) -> void:
	low_quality=enabled
	if is_instance_valid(particles): particles.multimesh.visible_instance_count=80 if enabled else 160
func update_particles() -> void:
	if not is_instance_valid(particles): return
	var count=80 if low_quality else 160
	particles.multimesh.visible_instance_count=count
	for i in count:
		var phase=float(i)/count
		var t=fmod(phase*4.0+clock*0.35*flowing*maxf(0.4,flow_strength),4.0)
		var origin=plume_origins[i%plume_origins.size()] if not plume_origins.is_empty() else Vector3(-3.0+float(i%6)*0.95,-0.15,-0.6)
		var pos=origin+Vector3(sin(t*2.5+i*0.7)*0.12+t*0.1,t,cos(t*1.5+i)*0.12)
		var scale_value=0.8+t*0.4
		particles.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale_value),pos))
		particles.multimesh.set_instance_color(i,Color("c5b071").lerp(Color("85bcc8"),phase))
	nutrient_count=clampi(int(nutrient_level/100*56),0,56)
	food.multimesh.visible_instance_count=nutrient_count
	food_positions.clear()
	for i in nutrient_count:
		var pos=Vector3(sin(i*7.3+clock*0.08)*2.0,0.2+fposmod(i*0.31+clock*0.025,1.7),0.3+cos(i*3.3)*0.75)
		food.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,pos))
		food.multimesh.set_instance_color(i,Color("e6c576"))
		food_positions.append(pos)
func think() -> void:
	for a in agents:
		var position_value=a.node.position
		var target=position_value+Vector3(sin(clock*0.4+a.phase),sin(clock*0.7+a.phase)*0.2,cos(clock*0.3+a.phase))*0.5
		var closest=INF
		a.feeding=false
		if a.kind=="grazer":
			for other in agents:
				if other.kind not in ["player","rival"]: continue
				var distance=position_value.distance_squared_to(other.node.position)
				if distance<closest: closest=distance; target=other.node.position
			if closest<0.12 and a.cooldown<=0:
				a.pulse=1.0
				a.cooldown=3.0
				a.feeding=true
		elif a.kind in ["player","rival"]:
			for food_position in food_positions:
				var distance=position_value.distance_squared_to(food_position)
				if distance<closest: closest=distance; target=food_position
			if closest<0.08 and a.cooldown<=0:
				a.pulse=0.6
				a.cooldown=2.0
				a.feeding=true
		if a.kind=="player":
			for other in agents:
				if other.kind=="grazer" and position_value.distance_to(other.node.position)<0.75:
					target=position_value+(position_value-other.node.position)*2.0
			a.target=target
		else: a.target=target
func _process(delta: float) -> void:
	clock+=delta
	ai_clock+=delta
	if ai_clock>=0.15:
		ai_clock=0
		update_particles()
		think()
	for a in agents:
		a.birth=minf(1,a.birth+delta*0.9)
		a.cooldown=maxf(0,a.cooldown-delta)
		a.pulse=maxf(0,a.pulse-delta)
		var direction=(a.target-a.node.position).normalized()
		var speed=0.21 if a.kind=="player" else (0.36 if a.kind=="grazer" else 0.17)
		if a.kind=="player" and "motility" in state.get("tech",[]): speed*=1.5
		if a.kind=="player" and state.get("lineage",{}).get("trait")=="fast": speed*=1.25
		a.velocity=a.velocity.lerp(direction*speed,minf(1,delta*2.0))
		a.node.position+=a.velocity*delta+Vector3(0.035*sin(clock+a.phase),0.02*sin(clock*1.5+a.phase),0)*delta*flowing
		a.node.position.x=clampf(a.node.position.x,-2.0,2.0)
		a.node.position.y=clampf(a.node.position.y,0.05,2.2)
		a.node.position.z=clampf(a.node.position.z,-0.2,1.6)
		if a.velocity.length()>0.03:
			var up_axis=Vector3.FORWARD if absf(a.velocity.normalized().dot(Vector3.UP))>0.98 else Vector3.UP
			a.node.look_at(a.node.position+a.velocity,up_axis)
		var pulse=1.0+sin(clock*2+a.phase)*0.025+a.pulse*0.04
		a.node.scale=Vector3.ONE*maxf(0.08,a.birth)*pulse*(body_scale if a.kind=="player" else 1.0)
		if is_instance_valid(a.tail): a.tail.rotation.z=sin(clock*8+a.phase)*0.25

