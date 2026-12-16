class_name CampaignModel
extends RefCounted
## Native port of web/game/model.js. Save schema remains cross-platform version 1.
const Ecology = preload("res://scripts/ecology.gd")
const CAP = 240.0
static var _catalog: Dictionary={}
static func content_catalog() -> Dictionary:
	if _catalog.is_empty():
		_catalog=JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign.json"))
	return _catalog
var data: Dictionary=content_catalog()
var s: Dictionary = {}
var error := ""

func find(items: Array, id: Variant) -> Dictionary:
	for item in items:
		if item is Dictionary and item.get("id") == id:
			return item
	return {}

func has_tech(id: String) -> bool:
	return id in s.tech
func world() -> Dictionary:
	return find(data.worlds, s.world)
func site(id: Variant) -> Dictionary:
	return find(s.sites, id)
func lineage(id: Variant) -> Dictionary:
	return find(s.lineages, id)
func colony(id: Variant) -> Dictionary:
	for c in s.colonies:
		if c.site == id:
			return c
	return {}
func homes() -> Array:
	return s.colonies.filter(func(c): return c.site < 10)
func offworlds() -> Array:
	return s.colonies.filter(func(c): return c.site >= 10)
func diversity() -> int:
	var ids = {}
	for c in s.colonies:
		ids[c.lineage] = true
	return ids.size()
func population() -> float:
	var total = 0.0
	for c in s.colonies:
		total += c.population
	return total
func random_value() -> float:
	var x = int(s.rng)
	x = (x ^ ((x << 13) & 0xffffffff)) & 0xffffffff
	x = (x ^ (x >> 17)) & 0xffffffff
	x = (x ^ ((x << 5) & 0xffffffff)) & 0xffffffff
	s.rng = x
	return float(x) / 4294967296.0
func seed_hash(text: String) -> int:
	var value = 2166136261
	for i in text.length():
		var cp = text.unicode_at(i)
		if cp > 65535:
			cp = 0xd800 + ((cp - 0x10000) >> 10)
		value = ((value ^ cp) * 16777619) & 0xffffffff
	return value if value != 0 else 1
func note(text: String, kind := "note") -> void:
	s.log.push_front({"turn":s.turn,"text":text,"type":kind})
	if s.log.size() > 100:
		s.log.resize(100)
func change(amounts: Dictionary) -> void:
	for key in amounts:
		s.resources[key] = clampf(s.resources[key] + amounts[key], 0, CAP)
func afford(cost: Dictionary) -> bool:
	for key in cost:
		if s.resources[key] < cost[key]:
			return false
	return true
func pay(cost: Dictionary) -> bool:
	if not afford(cost):
		return false
	for key in cost:
		s.resources[key] -= cost[key]
	return true
func event_cost(cost: Dictionary) -> Dictionary:
	var result = {}
	for key in cost:
		result[key] = ceilf(cost[key] * (0.75 if has_tech("sensing") else 1.0))
	return result
func schedule() -> void:
	var options = data.events.filter(func(e): return e.min <= s.stage and e.id != s.lastEvent)
	s.nextEvent = options[int(random_value() * options.size())].id
	s.eventAt = s.turn + 6 + int(random_value() * 4)
func create(options: Dictionary = {}) -> Dictionary:
	var world_id = options.get("world", "pelagos")
	if find(data.worlds, world_id).is_empty():
		world_id = "pelagos"
	var difficulty = options.get("difficulty", "standard")
	if difficulty not in ["gentle", "standard", "severe"]:
		difficulty = "standard"
	var seed_text = str(options.get("seed", "a-living-universe")).left(48)
	if seed_text.is_empty():
		seed_text = "a-living-universe"
	s = {"version":1,"world":world_id,"seed":seed_text,"difficulty":difficulty,"rng":seed_hash(seed_text+world_id),"stage":0,"turn":0,"stageTurn":0,"status":"playing","resources":{"energy":48.0,"material":38.0,"insight":18.0},"stability":76.0,"oxygen":2.0,"policy":"balanced","selected":0,"tech":[],"lineages":[{"id":0,"name":"First filament","parent":null,"born":0,"trait":"generalist","metabolism":"chemical"}],"nextLineage":1,"colonies":[{"site":0,"lineage":0,"health":92.0,"population":22.0,"born":0}],"sites":(data.habitats+data.stars).duplicate(true),"missions":[],"effects":[],"pendingEvent":null,"nextEvent":null,"eventAt":0,"lastEvent":null,"log":[],"history":[],"offworldStreak":0,"stats":{"branches":0,"settlements":1,"losses":0,"events":0,"restorations":0}}
	for n in s.sites:
		n.nutrients = 70 + random_value()*25
		n.gradient = floor(n.gradient*(0.9+random_value()*0.2)*100+0.5)/100.0
	note("Warm water crosses mineral walls. A chemical lineage takes hold in the first pore.", "milestone")
	schedule()
	if options.get("ecology",true):
		s.version=2
		s.ecology=Ecology.seed_state(self)
	return s
func yields(c: Dictionary) -> Dictionary:
	var n = site(c.site)
	var l = lineage(c.lineage)
	var w = world()
	var chemical = 1.0
	var light = 1.0
	for e in s.effects:
		if e.kind == "chemical": chemical = 0.45
		if e.kind == "light": light = 0.35
	var energy = 2.7*n.gradient*w.energy*chemical*(1.25 if has_tech("catalysis") else 1.0)
	if l.metabolism == "light": energy = 3.6*n.light*w.light*light
	if l.metabolism == "recycler": energy = 2.2
	energy *= 0.5 + minf(1.0, c.population/30.0)*0.5
	if l.trait == "efficient": energy *= 1.2
	energy += (1.5 if has_tech("pumps") else 0.0) - (0.9+c.population*0.013) - (0.4 if has_tech("multicell") else 0.0)
	var suff = 0.35 + n.nutrients/130.0
	var material = (0.9+n.gradient*0.65)*w.material*suff
	var insight = 0.6 + (0.2 if has_tech("heredity") else 0.0)
	var growth = (1.7 if s.policy == "growth" else (0.3 if s.policy == "conserve" else 0.95))*suff*(1.45 if has_tech("multicell") else 1.0)
	if l.trait == "fast": growth *= 1.35
	if l.trait in ["efficient", "resilient"]: growth *= 0.85
	if has_tech("armor"): growth -= 0.15
	var symbiosis = has_tech("symbiosis") and diversity() >= 3
	if symbiosis:
		growth += 0.3
		material += 0.25
	if s.policy == "study":
		insight += 1
		growth *= 0.65
		energy -= 0.45
	if s.policy == "growth":
		energy -= 0.5
		material *= 0.85
	var damage = 0.5+n.stress*0.65+w.stress+(0.6 if l.trait == "fast" else 0)+(1.2 if n.nutrients < 20 else 0)
	if s.difficulty == "gentle": damage *= 0.65
	if s.difficulty == "severe": damage *= 1.35
	if l.trait == "heat" and n.kind in ["vent", "volcanic"]: damage -= 1.4
	if l.trait == "resilient": damage -= 1.2
	if has_tech("membrane"): damage -= 1.3
	if has_tech("armor"): damage -= 1.4
	if l.metabolism == "chemical" and s.oxygen > 45 and not has_tech("oxygen"): damage += (s.oxygen-45)*0.06
	if s.stability < 35: damage += 1.5
	var repair = (3.3 if s.policy == "conserve" else 1.0)+(0.5 if symbiosis else 0.0)
	var eco=Ecology.modifiers(self,c)
	return {"energy":energy*eco["yield"],"material":material*eco["yield"],"insight":insight,"growth":growth*eco.growth,"health":repair-maxf(0.15,damage)+eco.health}
func forecast() -> Dictionary:
	var result = {"energy":0.0,"material":0.0,"insight":1.0+(1.0 if has_tech("heredity") else 0.0),"growth":0.0,"health":0.0}
	for c in s.colonies:
		var y = yields(c)
		for key in result: result[key] += y[key]
	if has_tech("regulation"): result.energy -= 1
	return result
func goals() -> Array:
	var kinds = {}
	for c in homes(): kinds[site(c.site).kind] = true
	return [
		[has_tech("catalysis"),has_tech("membrane"),s.resources.energy>=35 and s.resources.material>=25],
		[has_tech("heredity"),has_tech("pumps"),homes().size()>=3],
		[diversity()>=3,homes().size()>=5,has_tech("symbiosis")],
		[has_tech("cycles") and has_tech("dormancy"),homes().size()>=7 and kinds.size()>=3,population()>=130,s.stability>=55],
		[has_tech("radiation") and has_tech("arks"),offworlds().size()>=3,s.offworldStreak>=5,diversity()>=3 and not homes().is_empty()]
	][int(s.stage)]
func ready() -> bool:
	return s.status == "playing" and s.pendingEvent == null and goals().all(func(g): return g)
func colonize_cost() -> Dictionary:
	return {"energy":ceilf(20*(0.7 if has_tech("motility") else 1.0)),"material":ceilf(24*(0.7 if has_tech("motility") else 1.0))}
func launch_cost() -> Dictionary:
	var factor = 0.8 if has_tech("navigation") else 1.0
	return {"energy":ceilf(55*factor),"material":ceilf(50*factor),"insight":ceilf(12*factor)}
func research_reason(id: String) -> String:
	var t = find(data.techs, id)
	if t.is_empty(): return "Unknown adaptation."
	if has_tech(id): return "Already developed."
	if t.stage > s.stage: return "Available in a later epoch."
	for requirement in t.requires:
		if not has_tech(requirement): return "Develop " + find(data.techs, requirement).name + " first."
	if not afford(t.cost): return "Gather more resources."
	return ""
func prune() -> void:
	for c in s.colonies:
		if c.health <= 0 or c.population < 1:
			note("The colony at " + site(c.site).name + " was lost.", "loss")
			s.stats.losses += 1
	s.colonies = s.colonies.filter(func(c): return c.health>0 and c.population>=1)
	if s.colonies.is_empty() and s.missions.is_empty():
		s.status = "lost"
		note("The final living pattern has dispersed.", "loss")
func advance() -> void:
	s.turn += 1
	var f = forecast()
	change({"energy":f.energy,"material":f.material,"insight":f.insight})
	for c in s.colonies:
		var n = site(c.site)
		var l = lineage(c.lineage)
		var y = yields(c)
		var starve = (3.0 if has_tech("dormancy") else 6.0) if s.resources.energy<=0 else 0.0
		c.health = clampf(c.health+y.health-starve,0,100)
		c.population = clampf(c.population+(-1.5 if starve>0 else y.growth),0,68 if has_tech("multicell") else 48)
		n.nutrients = clampf(n.nutrients-c.population*0.055*(0.7 if s.world=="nival" else 1.0)+(2.8 if l.metabolism=="recycler" else 0.0),0,100)
	for n in s.sites: n.nutrients = clampf(n.nutrients+(1.6 if has_tech("cycles") else 0.8),0,100)
	var photo = s.colonies.filter(func(c): return lineage(c.lineage).metabolism=="light").size()
	s.oxygen = clampf(s.oxygen+photo*0.65-0.12,0,100)
	var stressed = homes().filter(func(c): return site(c.site).nutrients<25).size()
	s.stability = clampf(s.stability-0.22-stressed*0.45+(0.28 if diversity()>=3 else 0.0)+(1.5 if has_tech("cycles") else 0.0)+(2.0 if has_tech("regulation") else 0.0),0,100)
	for m in s.missions:
		m.remaining -= 1
		if m.remaining == 0:
			s.colonies.append({"site":m.site,"lineage":m.lineage,"health":85.0,"population":16.0,"born":s.turn})
			s.stats.settlements += 1
			note("A seed ark has established life on " + site(m.site).name + ".", "milestone")
	s.missions = s.missions.filter(func(m): return m.remaining>0)
	for e in s.effects: e.remaining -= 1
	s.effects = s.effects.filter(func(e): return e.remaining>0)
	Ecology.advance(self)
	prune()
	if s.stage==4 and offworlds().size()>=3 and diversity()>=3 and not homes().is_empty(): s.offworldStreak += 1
	else: s.offworldStreak = 0
	if s.turn>=s.eventAt and s.status=="playing":
		s.pendingEvent = s.nextEvent
		note(find(data.events,s.pendingEvent).name+" — a response is needed.","event")
func fail(message: String) -> bool:
	error = message
	return false
func act(action: String, args: Dictionary = {}) -> bool:
	error = ""
	if s.status != "playing": return fail("This journey has ended.")
	if s.pendingEvent != null: return fail("Resolve the environmental event first.")
	var c = colony(s.selected)
	var n = site(s.selected)
	match action:
		"protect","cooperate","recycle","limit_rivals":
			if not Ecology.act(self,action): return false
		"study":
			change({"insight":8})
			note("A pattern is preserved. +8 insight.")
		"harvest":
			if c.is_empty(): return fail("Select an occupied habitat.")
			if n.nutrients<15: return fail("This habitat needs time to recover.")
			n.nutrients = clampf(n.nutrients-14,0,100)
			change({"energy":14,"material":12})
			note("Harvested resources from "+n.name+"; local nutrients fell by 14.")
		"repair":
			if c.is_empty(): return fail("Select an occupied habitat.")
			if not pay({"energy":10,"material":8}): return fail("Repair needs 10 energy and 8 material.")
			c.health = clampf(c.health+30,0,100)
			note("Repaired the colony at "+n.name+".")
		"restore":
			if c.is_empty(): return fail("Select an occupied habitat.")
			if not pay({"energy":12,"material":10}): return fail("Restoration needs 12 energy and 10 material.")
			n.nutrients = clampf(n.nutrients+35,0,100)
			s.stability = clampf(s.stability+8,0,100)
			s.stats.restorations += 1
			note("Restored nutrient flows at "+n.name+". +8 stability.")
		"colonize":
			if n.is_empty() or n.id>=10 or n.stage>s.stage: return fail("This habitat is not accessible yet.")
			if not c.is_empty(): return fail("A colony already occupies this habitat.")
			if s.stage<1: return fail("Complete the mineral cradle before expanding.")
			var sources = s.colonies.filter(func(item): return item.population>=12 and (not args.has("lineage") or item.lineage==args.lineage))
			if sources.is_empty(): return fail("The chosen lineage needs a source colony with 12 population.")
			if not pay(colonize_cost()): return fail("Gather resources for colonization.")
			var source = sources[0]
			source.population -= 4
			s.colonies.append({"site":n.id,"lineage":source.lineage,"health":82.0,"population":12.0,"born":s.turn})
			s.stats.settlements += 1
			note("A daughter colony settles in "+n.name+".","milestone")
		"branch":
			if not has_tech("heredity") or c.is_empty(): return fail("Select a colony after developing inheritance.")
			if s.lineages.size()>=24: return fail("The lineage archive is full.")
			var parent = lineage(c.lineage)
			var met = find(data.metabolisms,args.get("metabolism",""))
			var specialization = find(data.traits,args.get("trait",""))
			if met.is_empty() or specialization.is_empty(): return fail("Select a metabolism and a trait.")
			if met.requires!=null and not has_tech(met.requires): return fail("Develop "+find(data.techs,met.requires).name+" first.")
			if parent.metabolism==met.id and parent.trait==specialization.id: return fail("Choose a different trait or metabolism to branch.")
			if not pay({"insight":16,"material":12,"energy":10}): return fail("Branching needs 16 insight, 12 material, and 10 energy.")
			var id = int(s.nextLineage)
			s.nextLineage += 1
			var names = ["Aurea","Thalassa","Virelia","Nacre","Orison","Myra","Silex","Lumen","Coral","Halo","Echo","Astra"]
			var branch_name = names[(id-1)%12]+(" "+str(ceili(id/12.0)) if id>12 else "")
			s.lineages.append({"id":id,"name":branch_name,"parent":parent.id,"born":s.turn,"metabolism":met.id,"trait":specialization.id})
			c.lineage = id
			s.stats.branches += 1
			note(branch_name+" branches from "+parent.name+" as a "+met.name.to_lower()+".","milestone")
		"research":
			var reason = research_reason(args.get("id",""))
			if not reason.is_empty(): return fail(reason)
			var t = find(data.techs,args.id)
			pay(t.cost)
			s.tech.append(t.id)
			note(t.name+" becomes part of the living system.","milestone")
		"launch":
			if s.stage!=4 or not has_tech("arks"): return fail("Develop seed arks in the dispersal epoch.")
			if n.is_empty() or n.id<10 or not c.is_empty() or s.missions.any(func(m): return m.site==n.id): return fail("Select an unseeded neighboring world.")
			var sources = s.colonies.filter(func(item): return not args.has("lineage") or item.lineage==args.lineage)
			if sources.is_empty(): return fail("A living source colony of the chosen lineage is required.")
			if not pay(launch_cost()): return fail("Gather resources for a seed ark.")
			var duration = maxi(2,int(n.distance)-(2 if has_tech("navigation") else 0))
			s.missions.append({"site":n.id,"lineage":sources[0].lineage,"remaining":duration,"total":duration})
			note("A seed ark sets out for "+n.name+".","milestone")
		"wait": note("The living system continues for another generation.")
		_: return fail("Unknown action.")
	advance()
	return true
func hurt(amount: float) -> void:
	for c in s.colonies:
		c.health = clampf(c.health-amount*(0.65 if has_tech("armor") else 1.0)*(0.65 if lineage(c.lineage).trait=="resilient" else 1.0),0,100)
func resolve(choice_id: String) -> bool:
	if s.pendingEvent==null or s.status!="playing": return fail("No event is awaiting a response.")
	var e = find(data.events,s.pendingEvent)
	var choice = find(e.choices,choice_id)
	if choice.is_empty(): return fail("Unknown response.")
	if not pay(event_cost(choice.cost)): return fail("Not enough resources for this response.")
	match e.id:
		"flow":
			if choice_id=="endure": s.effects.append({"kind":"chemical","remaining":3})
		"heat":
			if choice_id=="exploit":
				change({"energy":22})
				hurt(12)
		"bloom": change({"material":22} if choice_id=="material" else {"insight":18})
		"parasite":
			if choice_id=="adapt":
				change({"insight":14})
				var c = colony(s.selected)
				if c.is_empty() and not s.colonies.is_empty(): c=s.colonies[0]
				if not c.is_empty():
					c.population=maxf(0,c.population-5)
					c.health=clampf(c.health-8,0,100)
		"oxygen":
			if choice_id=="buffer": s.stability=clampf(s.stability+4,0,100)
			else:
				change({"insight":12})
				s.oxygen=clampf(s.oxygen+6,0,100)
				if not has_tech("oxygen"):
					for c in s.colonies:
						if lineage(c.lineage).metabolism=="chemical": c.health=clampf(c.health-10,0,100)
		"winter":
			if choice_id=="endure": s.effects.append({"kind":"light","remaining":3})
		"rift":
			if choice_id=="hold":
				change({"material":25})
				hurt(14)
				s.stability=clampf(s.stability-8,0,100)
		"flare":
			if choice_id=="dormant":
				change({"insight":10})
				for c in s.colonies: c.population=maxf(1,c.population-8.0/maxi(1,s.colonies.size()))
	note(e.name+": "+choice.name+".","event")
	s.pendingEvent=null
	s.lastEvent=e.id
	s.stats.events+=1
	prune()
	schedule()
	return true
func ascend() -> bool:
	if not ready(): return fail("Complete every epoch objective first.")
	s.history.append({"stage":s.stage,"turn":s.turn,"population":floor(population()+0.5),"lineages":diversity()})
	if s.stage==4:
		s.status="won"
		note("Life now persists across four worlds. The universe holds more than one living shore.","milestone")
	else:
		s.stage+=1
		s.stageTurn=s.turn
		change({"energy":25,"material":20,"insight":12})
		note("A new epoch: "+data.stages[int(s.stage)].name+".","milestone")
		schedule()
	return true
func set_policy(id: String) -> bool:
	if s.status!="playing" or id not in ["balanced","growth","conserve","study"]: return false
	s.policy=id
	return true
func select(id: int) -> bool:
	if site(id).is_empty(): return false
	s.selected=id
	return true
func serialize() -> String:
	return JSON.stringify({"game":"LUCA: A Living Universe","version":s.version,"state":s})

func valid_number(value: Variant, low: float, high: float, integer := false) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value>=low and value<=high and (not integer or float(value)==floor(float(value)))
func dictionaries(value: Variant, maximum: int) -> bool:
	return value is Array and value.size()<=maximum and value.all(func(item): return item is Dictionary)
func validate_state(candidate: Dictionary) -> bool:
	var keys = ["version","world","seed","difficulty","rng","stage","turn","stageTurn","status","resources","stability","oxygen","policy","selected","tech","lineages","nextLineage","colonies","sites","missions","effects","pendingEvent","nextEvent","eventAt","lastEvent","log","history","offworldStreak","stats"]
	for key in keys:
		if not candidate.has(key): return false
	var t = candidate
	if not valid_number(t.version,1,2,true) or find(data.worlds,t.world).is_empty() or t.difficulty not in ["gentle","standard","severe"] or t.status not in ["playing","won","lost"]: return false
	if not (t.seed is String) or t.seed.length()>48 or t.policy not in ["balanced","conserve","growth","study"]: return false
	for field in ["stage","turn","stageTurn","rng","nextLineage","selected","eventAt","offworldStreak"]:
		if not valid_number(t[field],0,4294967295,true): return false
	if t.stage>4 or t.turn>1000000 or t.stageTurn>t.turn or t.nextLineage<1 or t.eventAt>t.turn+10: return false
	if not valid_number(t.stability,0,100) or not valid_number(t.oxygen,0,100) or not (t.resources is Dictionary): return false
	for field in ["energy","material","insight"]:
		if not valid_number(t.resources.get(field),0,CAP): return false
	if not (t.tech is Array) or t.tech.size()>data.techs.size(): return false
	var unique = {}
	for id in t.tech:
		if find(data.techs,id).is_empty() or unique.has(id): return false
		unique[id]=true
	if not dictionaries(t.lineages,24) or t.lineages.is_empty(): return false
	unique.clear()
	for l in t.lineages:
		if not valid_number(l.get("id"),0,t.nextLineage-1,true) or unique.has(l.id): return false
		unique[l.id]=true
		if not (l.get("name") is String) or l.name.length()>60 or find(data.traits,l.get("trait")).is_empty() or find(data.metabolisms,l.get("metabolism")).is_empty() or not valid_number(l.get("born"),0,t.turn): return false
		if not l.has("parent"): return false
		if l.parent!=null and (not valid_number(l.parent,0,l.id-1,true) or find(t.lineages,l.parent).is_empty()): return false
	var sites = data.habitats+data.stars
	if not dictionaries(t.sites,14) or t.sites.size()!=sites.size(): return false
	for i in sites.size():
		var n=t.sites[i]
		if n.get("id")!=sites[i].id or not valid_number(n.get("nutrients"),0,100) or not valid_number(n.get("gradient"),0.1,3): return false
		var authoritative=sites[i].duplicate(true)
		authoritative.nutrients=n.nutrients
		authoritative.gradient=n.gradient
		t.sites[i]=authoritative
	if find(t.sites,t.selected).is_empty() or not dictionaries(t.colonies,14): return false
	unique.clear()
	for c in t.colonies:
		if not c.has_all(["site","lineage","population","health","born"]): return false
		if find(t.sites,c.site).is_empty() or find(t.lineages,c.lineage).is_empty() or unique.has(c.site): return false
		if not valid_number(c.health,0,100) or not valid_number(c.population,0,68) or not valid_number(c.born,0,t.turn): return false
		unique[c.site]=true
	if not dictionaries(t.missions,4): return false
	for m in t.missions:
		if not m.has_all(["site","lineage","remaining","total"]) or find(data.stars,m.site).is_empty() or find(t.lineages,m.lineage).is_empty() or unique.has(m.site): return false
		if not valid_number(m.remaining,1,6,true) or not valid_number(m.total,m.remaining,6,true): return false
		unique[m.site]=true
	if not dictionaries(t.effects,8): return false
	for e in t.effects:
		if e.get("kind") not in ["chemical","light"] or not valid_number(e.get("remaining"),1,3,true): return false
	if t.pendingEvent!=null and find(data.events,t.pendingEvent).is_empty(): return false
	if find(data.events,t.nextEvent).is_empty(): return false
	if t.lastEvent!=null and find(data.events,t.lastEvent).is_empty(): return false
	if not dictionaries(t.log,100) or not dictionaries(t.history,5): return false
	for entry in t.log:
		if not (entry.get("text") is String) or entry.text.length()>500 or not valid_number(entry.get("turn"),0,t.turn) or entry.get("type") not in ["note","event","loss","milestone"]: return false
	for entry in t.history:
		if not valid_number(entry.get("stage"),0,4,true) or not valid_number(entry.get("turn"),0,t.turn) or not valid_number(entry.get("population"),0,1000) or not valid_number(entry.get("lineages"),0,24): return false
	if not (t.stats is Dictionary): return false
	for field in ["branches","settlements","losses","events","restorations"]:
		if not valid_number(t.stats.get(field),0,1000000): return false
	return Ecology.validate(self,t)
func deserialize(text: String) -> bool:
	error=""
	if text.length()>500000: return fail("Save files must be smaller than 500 KB.")
	var parser=JSON.new()
	if parser.parse(text)!=OK: return fail("The save is not valid JSON.")
	var wrapper=parser.data
	if not (wrapper is Dictionary) or wrapper.get("game")!="LUCA: A Living Universe" or not valid_number(wrapper.get("version"),1,2,true) or not (wrapper.get("state") is Dictionary): return fail("This is not a compatible LUCA save.")
	if wrapper.state.get("version")!=wrapper.version: return fail("Save versions do not match.")
	var candidate=wrapper.state.duplicate(true)
	if not validate_state(candidate): return fail("The save contains invalid campaign data.")
	s=candidate
	return true
