class_name LucaEcology
extends RefCounted
## Bounded guild model. Ecological state advances only on campaign generations.
const VERSION = 1
static func seed_state(model: RefCounted) -> Dictionary:
	var habitats=[]
	for n in model.s.sites:
		var variation=float(model.seed_hash(model.s.seed+"/ecology/"+str(int(n.id)))%1000)/1000.0
		habitats.append({"site":n.id,"rivals":12.0+variation*9.0,"predators":0.0,"mutualists":2.0+variation*3.0,"detritus":12.0,"wards":0,"current":0.85+variation*0.3})
	return {"version":VERSION,"tick":model.s.turn,"sites":habitats,"last":[],"stats":{"protection":0,"cooperation":0,"recycling":0,"competition":0,"grazing":0.0,"recovered":0.0}}
static func habitat(model: RefCounted,id: Variant) -> Dictionary:
	if not model.s.has("ecology"): return {}
	for n in model.s.ecology.sites:
		if n.site==id: return n
	return {}
static func modifiers(model: RefCounted,c: Dictionary) -> Dictionary:
	var e=habitat(model,c.site)
	if e.is_empty(): return {"yield":1.0,"growth":1.0,"health":0.0,"grazing":0.0,"competition":0.0,"support":0.0}
	var competition=e.rivals/65.0
	var support=e.mutualists/60.0
	var grazing=e.predators/24.0
	if model.has_tech("armor"): grazing*=0.55
	if model.has_tech("motility"): grazing*=0.55
	if model.lineage(c.lineage).trait=="resilient": grazing*=0.7
	if e.wards>0: grazing*=0.25
	return {"yield":clampf(1.0-competition*0.22+support*0.12,0.6,1.15),"growth":clampf(1.0-competition*0.2+support*0.18,0.65,1.2),"health":support*0.7-grazing,"grazing":grazing,"competition":competition,"support":support}
static func advance(model: RefCounted) -> void:
	if not model.s.has("ecology"): return
	var s=model.s
	var ecology=s.ecology
	ecology.tick=s.turn
	ecology.last=[]
	for e in ecology.sites:
		var n=model.site(e.site)
		var c=model.colony(e.site)
		var occupied=not c.is_empty()
		# Grazers consume both the rival guild and a bounded part of colony growth.
		var prey=e.rivals+(c.population*0.55 if occupied else 0.0)
		var nutrient_limit=n.nutrients/100.0
		var rival_births=e.rivals*0.055*nutrient_limit*(1.0-e.rivals/65.0)
		var eaten=minf(e.rivals,e.predators*0.055)
		e.rivals=clampf(e.rivals+rival_births-eaten-0.12,0,65)
		if s.stage>=2:
			if e.predators<0.25 and prey>30: e.predators=2.8
			var predator_change=0.018*(prey-25.0)-e.predators*0.025
			e.predators=clampf(e.predators+predator_change,0,24)
		if e.wards>0:
			e.predators=maxf(0,e.predators-0.6)
			e.wards-=1
		var support_growth=0.035 if model.has_tech("symbiosis") and occupied else -0.008
		e.mutualists=clampf(e.mutualists+support_growth*e.mutualists,0,60)
		var discarded=(c.population*0.018 if occupied else 0.08)+eaten*0.8
		e.detritus=clampf(e.detritus+discarded,0,100)
		var recycled=minf(e.detritus,e.mutualists*0.025)
		e.detritus-=recycled
		n.nutrients=clampf(n.nutrients-e.rivals*0.014+recycled*(1.4 if model.has_tech("cycles") else 1.0),0,100)
		if occupied:
			var modifier=modifiers(model,c)
			var loss=minf(maxf(0,c.population-1),modifier.grazing*0.12)
			c.population-=loss
			ecology.stats.grazing+=loss
			if modifier.grazing>0.35: ecology.last.append(n.name+": grazers are testing the colony. Armor, movement, or protection can help.")
			if n.nutrients<30: ecology.last.append(n.name+": depleted nutrients are intensifying competition.")
		if e.site>=10 and not occupied:
			# In this speculative campaign, unseeded worlds have no resident biosphere.
			e.rivals=0.0
			e.predators=0.0
			e.mutualists=0.0
static func act(model: RefCounted,action: String) -> bool:
	var e=habitat(model,model.s.selected)
	var c=model.colony(model.s.selected)
	if e.is_empty() or c.is_empty(): return model.fail("Select a living colony with an active ecosystem.")
	var n=model.site(c.site)
	match action:
		"protect":
			if not model.pay({"energy":8,"material":8}): return model.fail("Protection needs 8 energy and 8 material.")
			e.wards=4
			e.predators*=0.65
			model.s.ecology.stats.protection+=1
			model.note("Protected "+n.name+" against grazers for four generations. Rival competitors may now grow.")
		"cooperate":
			if model.s.stage<1: return model.fail("Develop first cells before establishing mutualists.")
			if not model.pay({"material":12,"insight":8}): return model.fail("Cooperation needs 12 material and 8 insight.")
			e.mutualists=clampf(e.mutualists+18,0,60)
			e.rivals*=0.85
			model.s.ecology.stats.cooperation+=1
			model.note("Mutualists establish at "+n.name+". They share resources and recycle organic leftovers.")
		"recycle":
			if e.detritus<8: return model.fail("At least 8 organic leftovers are needed to recycle.")
			if not model.pay({"energy":6}): return model.fail("Recycling needs 6 energy.")
			var amount=minf(24,e.detritus)
			e.detritus-=amount
			n.nutrients=clampf(n.nutrients+amount*0.8,0,100)
			model.change({"material":amount*0.5})
			model.s.ecology.stats.recycling+=1
			model.s.ecology.stats.recovered+=amount
			model.note("Recycled %.0f organic leftovers at %s; recovered nutrients and material." %[amount,n.name])
		"limit_rivals":
			if not model.pay({"energy":10}): return model.fail("Limiting rivals needs 10 energy.")
			var removed=e.rivals*0.45
			e.rivals-=removed
			e.detritus=clampf(e.detritus+removed*0.5,0,100)
			model.s.ecology.stats.competition+=1
			model.note("Reduced competition at "+n.name+". Fewer rivals also means less food for grazers.")
		_: return model.fail("Unknown ecological action.")
	return true
static func validate(model: RefCounted,candidate: Dictionary) -> bool:
	if not candidate.has("ecology"): return candidate.version==1
	if candidate.version!=2: return false
	var e=candidate.ecology
	if not (e is Dictionary) or e.get("version")!=VERSION or not model.valid_number(e.get("tick"),0,candidate.turn,true): return false
	if not model.dictionaries(e.get("sites"),14) or e.sites.size()!=14: return false
	for i in e.sites.size():
		var n=e.sites[i]
		if n.get("site")!=i: return false
		for k in ["rivals","predators","mutualists","detritus"]:
			if not model.valid_number(n.get(k),0,100): return false
		if not model.valid_number(n.get("wards"),0,4,true) or not model.valid_number(n.get("current"),0.5,1.5): return false
	if not (e.get("last") is Array) or e.last.size()>28 or not e.last.all(func(t): return t is String and t.length()<250): return false
	if not (e.get("stats") is Dictionary): return false
	for k in ["protection","cooperation","recycling","competition","grazing","recovered"]:
		if not model.valid_number(e.stats.get(k),0,10000000): return false
	return true
