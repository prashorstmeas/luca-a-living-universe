'use strict';
const assert = require('node:assert/strict');
const M = require('../web/game/model.js');
const D = require('../web/game/data.js');
let checks=0;
function test(name,fn){fn();checks++;console.log('PASS '+name);}
test('same seed reproduces habitat and event state',()=>{assert.deepEqual(M.create({seed:'stardust'}),M.create({seed:'stardust'}));assert.notDeepEqual(M.create({seed:'stardust'}).sites,M.create({seed:'different'}).sites);});
test('invalid actions and unmet prerequisites cannot spend resources or advance time',()=>{const s=M.create(),before=M.serialize(s);assert.equal(M.act(s,'launch').ok,false);assert.equal(M.act(s,'research',{id:'arks'}).ok,false);assert.equal(M.act(s,'colonize').ok,false);assert.equal(M.serialize(s),before);});
test('each valid action advances once, while selection and priorities do not',()=>{const s=M.create();M.select(s,1);M.setPolicy(s,'study');assert.equal(s.turn,0);assert(M.act(s,'study').ok);assert.equal(s.turn,1);assert(s.resources.insight>26);});
test('branching needs inheritance, a living colony and a distinct specialization',()=>{const s=M.create();assert.equal(M.act(s,'branch',{trait:'resilient',metabolism:'chemical'}).ok,false);s.tech.push('heredity');s.resources={energy:100,material:100,insight:100};assert.equal(M.act(s,'branch',{trait:'generalist',metabolism:'chemical'}).ok,false);assert(M.act(s,'branch',{trait:'resilient',metabolism:'chemical'}).ok);assert.equal(s.lineages[1].parent,0);assert.equal(s.colonies[0].lineage,1);});
test('events block actions and resolve exactly once',()=>{const s=M.create();s.pendingEvent='heat';const turn=s.turn;assert.equal(M.act(s,'study').ok,false);assert(M.resolve(s,'exploit').ok);assert.equal(s.turn,turn);assert.equal(M.resolve(s,'exploit').ok,false);});
test('colony extinction ends a journey',()=>{const s=M.create();s.colonies[0].health=1;s.pendingEvent='heat';M.resolve(s,'exploit');assert.equal(s.status,'lost');assert.equal(M.act(s,'study').ok,false);});
test('save round trip preserves deterministic continuation',()=>{const s=M.create();for(let i=0;i<4;i++)M.act(s,'study');const restored=M.deserialize(M.serialize(s));assert.deepEqual(restored,s);M.act(s,'study');M.act(restored,'study');assert.deepEqual(restored,s);});
test('malformed and incompatible saves fail clearly',()=>{for(const mutate of [w=>w.version=2,w=>w.state.resources.energy=-10,w=>w.state.lineages[0].trait='unknown',w=>w.state.colonies[0].lineage=999,w=>w.state.sites=[],w=>w.state.missions=[{site:10,lineage:0,remaining:-1,total:2}]]){const w=JSON.parse(M.serialize(M.create()));mutate(w);assert.throws(()=>M.deserialize(JSON.stringify(w)));}assert.throws(()=>M.deserialize('bad'));});
test('oxygen creates a real metabolic tradeoff',()=>{const s=M.create();s.oxygen=90;const before=M.forecast(s).health;s.tech.push('oxygen');assert(M.forecast(s).health>before);});
test('seed arks arrive and victory requires sustained colonies',()=>{const s=M.create();s.stage=4;s.tech=['arks','radiation','dormancy'];s.resources={energy:200,material:200,insight:100};M.select(s,10);assert(M.act(s,'launch',{lineage:0}).ok);assert.equal(s.missions[0].remaining,2);M.act(s,'wait');M.act(s,'wait');assert(M.colony(s,10));assert(!M.ready(s));});
test('colonization respects the chosen source lineage',()=>{const s=M.create();s.stage=1;M.select(s,1);const before=M.serialize(s);assert.equal(M.act(s,'colonize',{lineage:99}).ok,false);assert.equal(M.serialize(s),before);});

function play(world,difficulty,seed,route='chemical'){
  const s=M.create({world,difficulty,seed});
  const needed=[['catalysis','membrane'],['heredity','pumps','armor'],['symbiosis'],['cycles','dormancy'],['radiation','arks']];
  if(route==='mixed')needed[2]=['photosynthesis','recycling','symbiosis'];
  for(let i=0;i<1500&&s.status==='playing';i++){
    if(s.pendingEvent){const e=D.events.find(e=>e.id===s.pendingEvent);const choice=e.choices.find(c=>M.afford(s,M.eventCost(s,c.cost)));assert(M.resolve(s,choice.id).ok);continue;}
    if(M.ready(s)){M.ascend(s);continue;}
    const weakest=s.colonies.reduce((a,b)=>a.health<b.health?a:b);
    M.setPolicy(s,weakest.health<75?'conserve':s.stage>=3?'growth':'balanced');
    if(weakest.health<35&&M.afford(s,{energy:10,material:8})){M.select(s,weakest.site);M.act(s,'repair');continue;}
    const pending=needed[s.stage].filter(id=>!M.has(s,id));
    const research=pending.find(id=>!M.researchReason(s,id));
    if(research){assert(M.act(s,'research',{id:research}).ok);continue;}
    const target=s.stage>=3?7:s.stage===2?5:s.stage===1?3:1;
    if(M.home(s).length<target&&M.afford(s,M.colonizeCost(s))){const n=s.sites.find(n=>n.id<10&&n.stage<=s.stage&&!M.colony(s,n.id));if(n){M.select(s,n.id);assert(M.act(s,'colonize',{lineage:0}).ok);continue;}}
    if(s.stage>=2&&M.diversity(s)<3&&M.afford(s,{energy:10,material:12,insight:16})){
      const originals=s.colonies.filter(c=>c.lineage===0);if(originals.length>=2){const c=originals[originals.length-1];M.select(s,c.site);let met='chemical';if(route==='mixed'){if(M.has(s,'photosynthesis')&&M.diversity(s)===1)met='light';if(M.has(s,'recycling')&&M.diversity(s)===2)met='recycler';}
      assert(M.act(s,'branch',{trait:M.diversity(s)===1?'resilient':'efficient',metabolism:met}).ok);continue;}}
    if(s.stage===4&&M.has(s,'arks')&&M.afford(s,M.launchCost(s))){const n=D.stars.find(n=>!M.colony(s,n.id)&&!s.missions.some(m=>m.site===n.id));if(n&&s.colonies.filter(c=>c.site>=10).length+s.missions.length<3){M.select(s,n.id);M.act(s,'launch',{lineage:s.lineages[(s.missions.length+s.colonies.filter(c=>c.site>=10).length)%s.lineages.length].id});continue;}}
    if(s.stability<58&&M.afford(s,{energy:12,material:10})){M.select(s,weakest.site);M.act(s,'restore');continue;}
    if(s.resources.energy<30||s.resources.material<30){const rich=s.colonies.find(c=>M.site(s,c.site).nutrients>=35);if(rich){M.select(s,rich.site);M.act(s,'harvest');continue;}}
    if(pending.length&&s.resources.insight<100){M.act(s,'study');continue;}
    M.act(s,'wait');
    for(const v of Object.values(s.resources))assert(Number.isFinite(v)&&v>=0&&v<=240);
  }
  assert.equal(s.status,'won',JSON.stringify({world,difficulty,route,stage:s.stage,turn:s.turn,goals:M.goals(s),resources:s.resources,colonies:s.colonies}));
  assert.deepEqual(M.deserialize(M.serialize(s)),s);return s.turn;
}
for(const world of D.worlds)for(const difficulty of ['gentle','standard','severe'])for(const route of ['chemical','mixed']){
  test('complete campaign: '+world.name+' / '+difficulty+' / '+route,()=>{const turns=play(world.id,difficulty,'test-'+world.id,route);console.log('  Journey completed in '+turns+' generations.');});
}
console.log(checks+' checks passed.');
