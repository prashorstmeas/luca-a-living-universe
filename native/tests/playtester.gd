extends RefCounted
## Deterministic test strategies; not a substitute for independent human playtests.
static func choose(m: RefCounted,route := "mixed",care := true) -> Dictionary:
	var s=m.s
	if s.pendingEvent!=null:
		var event=m.find(m.data.events,s.pendingEvent)
		for choice in event.choices:
			if m.afford(m.event_cost(choice.cost)): return {"op":"resolve","id":choice.id}
	if m.ready(): return {"op":"ascend"}
	var weak=s.colonies[0]
	for c in s.colonies:
		if c.health<weak.health: weak=c
	m.set_policy("conserve" if weak.health<76 else ("growth" if s.stage>=3 else "balanced"))
	if weak.health<35 and m.afford({"energy":10,"material":8}): return {"op":"act","action":"repair","site":weak.site}
	var needed=[["catalysis","membrane"],["heredity","pumps","armor"],["symbiosis"],["cycles","dormancy"],["radiation","arks"]]
	if route=="mixed": needed[2]=["photosynthesis","recycling","symbiosis"]
	if route=="mobile": needed[2]=["motility","symbiosis"]
	var pending=needed[int(s.stage)].filter(func(id): return not m.has_tech(id))
	for id in pending:
		if m.research_reason(id).is_empty(): return {"op":"act","action":"research","args":{"id":id}}
	if care and s.has("ecology"):
		var e=m.Ecology.habitat(m,weak.site)
		if e.predators>5 and e.wards==0 and m.afford({"energy":8,"material":8}): return {"op":"act","action":"protect","site":weak.site}
		if e.rivals>25 and s.resources.energy>90 and s.turn%13==0: return {"op":"act","action":"limit_rivals","site":weak.site}
		if s.stage>=2 and e.mutualists<15 and m.afford({"material":12,"insight":8}) and s.turn%7==0: return {"op":"act","action":"cooperate","site":weak.site}
	var target=7 if s.stage>=3 else (5 if s.stage==2 else (3 if s.stage==1 else 1))
	if m.homes().size()<target and m.afford(m.colonize_cost()):
		for n in s.sites:
			if n.id<10 and n.stage<=s.stage and m.colony(n.id).is_empty(): return {"op":"act","action":"colonize","site":n.id,"args":{"lineage":0}}
	if s.stage>=2 and m.diversity()<3 and m.afford({"energy":10,"material":12,"insight":16}):
		var originals=s.colonies.filter(func(c): return c.lineage==0)
		if originals.size()>=2:
			var metabolism="chemical"
			if route=="mixed":
				if m.diversity()==1 and m.has_tech("photosynthesis"): metabolism="light"
				if m.diversity()==2 and m.has_tech("recycling"): metabolism="recycler"
			return {"op":"act","action":"branch","site":originals[-1].site,"args":{"trait":"resilient" if m.diversity()==1 else "efficient","metabolism":metabolism}}
	if s.stage==4 and m.has_tech("arks") and m.afford(m.launch_cost()) and m.offworlds().size()+s.missions.size()<3:
		for n in m.data.stars:
			if m.colony(n.id).is_empty() and not s.missions.any(func(mission): return mission.site==n.id): return {"op":"act","action":"launch","site":n.id,"args":{"lineage":0}}
	if s.stability<58 and m.afford({"energy":12,"material":10}): return {"op":"act","action":"restore","site":weak.site}
	if s.resources.energy<30 or s.resources.material<30:
		for c in s.colonies:
			var e=m.Ecology.habitat(m,c.site)
			if care and not e.is_empty() and e.detritus>=16 and m.afford({"energy":6}) and s.resources.energy>=15: return {"op":"act","action":"recycle","site":c.site}
			if m.site(c.site).nutrients>=35: return {"op":"act","action":"harvest","site":c.site}
	return {"op":"act","action":"study" if not pending.is_empty() and s.resources.insight<100 else "wait"}
static func execute(m: RefCounted,plan: Dictionary) -> bool:
	if plan.has("site"): m.select(int(plan.site))
	match plan.op:
		"resolve": return m.resolve(plan.id)
		"ascend": return m.ascend()
		_: return m.act(plan.action,plan.get("args",{}))
