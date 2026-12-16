extends SceneTree
const Model=preload("res://scripts/campaign_model.gd")
const Bot=preload("res://tests/playtester.gd")
var assertions := 0
var failed := false
func check(ok: bool,text: String) -> void:
	assertions+=1
	if not ok:
		failed=true
		push_error(text)
func _initialize() -> void:
	call_deferred("run_tests")
func run_tests() -> void:
	var m=Model.new()
	m.create()
	check(m.s.version==2 and m.s.has("ecology"),"new games use ecological saves")
	var original=m.serialize()
	check(not m.act("cooperate") and original==m.serialize(),"early cooperation cannot spend resources")
	var e=m.Ecology.habitat(m,0)
	var baseline=m.yields(m.s.colonies[0])
	e.rivals=60
	check(m.yields(m.s.colonies[0]).material<baseline.material,"competition reduces yields")
	e.predators=20
	var damage=m.Ecology.modifiers(m,m.s.colonies[0]).grazing
	m.s.tech.append("armor")
	check(m.Ecology.modifiers(m,m.s.colonies[0]).grazing<damage,"armor reduces grazing")
	m.s.tech.append("motility")
	check(m.Ecology.modifiers(m,m.s.colonies[0]).grazing<damage*0.4,"movement and armor combine")
	check(m.act("protect") and e.wards==3,"protection applies for the action plus three later generations")
	m.s.pendingEvent=null
	m.s.stage=2
	m.s.resources={"energy":100,"material":100,"insight":100}
	var support=e.mutualists
	check(m.act("cooperate") and e.mutualists>support,"mutualists establish")
	m.s.pendingEvent=null
	e.detritus=24
	var before=e.detritus
	check(m.act("recycle") and e.detritus<before and m.s.ecology.stats.recovered==24,"recycling consumes leftovers")
	var rivals=e.rivals
	m.s.pendingEvent=null
	check(m.act("limit_rivals") and e.rivals<rivals,"competition intervention works")
	var restored=Model.new()
	check(restored.deserialize(m.serialize()),"version 2 ecology restores")
	check(JSON.parse_string(restored.serialize())==JSON.parse_string(m.serialize()),"ecology save round trip")
	var classic=Model.new()
	classic.create({"ecology":false})
	check(restored.deserialize(classic.serialize()) and not restored.s.has("ecology"),"classic saves remain classic")
	for field in ["sites","stats","last","tick"]:
		var envelope=JSON.parse_string(m.serialize())
		envelope.state.ecology[field]="bad"
		check(not restored.deserialize(JSON.stringify(envelope)),"reject invalid ecology "+field)
	var neglect=Model.new()
	neglect.create({"world":"cinder","difficulty":"severe","seed":"pressure-test"})
	neglect.s.stage=2
	neglect.s.tech=["membrane"]
	neglect.s.resources={"energy":200,"material":200,"insight":100}
	neglect.s.colonies[0].health=20
	neglect.s.ecology.sites[0].predators=24
	neglect.s.ecology.sites[0].rivals=55
	var care=Model.new()
	check(care.deserialize(neglect.serialize()),"stress fixture restores")
	care.set_policy("conserve")
	for turn in 20:
		for game in [neglect,care]:
			if game.s.status!="playing": continue
			if game.s.pendingEvent!=null:
				var event=game.find(game.data.events,game.s.pendingEvent)
				for choice in event.choices:
					if game.afford(game.event_cost(choice.cost)):
						game.resolve(choice.id)
						break
			var action="protect" if game==care and game.Ecology.habitat(game,0).wards==0 else "wait"
			game.act(action)
	check(neglect.s.status=="lost" and care.s.status=="playing","active protection and repair prevent a grazer-driven extinction")
	var runs=[]
	for w in m.data.worlds:
		for difficulty in ["gentle","standard","severe"]:
			for seed_index in 4:
				for route in ["chemical","mixed","mobile"]:
					var game=Model.new()
					game.create({"world":w.id,"difficulty":difficulty,"seed":"ecology-test-"+str(seed_index)})
					var moves=0
					var actions={}
					while game.s.status=="playing" and moves<700:
						var plan=Bot.choose(game,route)
						var action=plan.get("action",plan.op)
						actions[action]=actions.get(action,0)+1
						check(Bot.execute(game,plan),"test strategy action: "+game.error)
						moves+=1
						for value in game.s.resources.values():
							check(is_finite(value) and value>=0 and value<=240,"bounded resources")
					check(game.s.status=="won","campaign victory: "+w.id+" / "+difficulty+" / "+route+" / "+str(seed_index)+" at epoch "+str(game.s.stage))
					runs.append({"world":w.id,"difficulty":difficulty,"seed":seed_index,"route":route,"result":game.s.status,"generations":game.s.turn,"losses":game.s.stats.losses,"final_population":game.population(),"actions":actions,"ecology":game.s.ecology.stats})
	var output=FileAccess.open("res://../docs/ecology-balance.json",FileAccess.WRITE)
	if output!=null:
		output.store_string(JSON.stringify({"runs":runs,"assertions":assertions,"automated_only":true},"  "))
		output.close()
	print("Ecology balance: ",runs.size()," campaigns; ",assertions," assertions; failed=",failed)
	quit(1 if failed else 0)
