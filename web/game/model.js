(function(root){
  'use strict';
  const D=typeof module!=='undefined'?require('./data.js'):root.LucaData;
  const VERSION=1,cap=240;
  const clamp=(v,a=0,b=100)=>Math.max(a,Math.min(b,v));
  const clone=v=>JSON.parse(JSON.stringify(v));
  const has=(s,id)=>s.tech.includes(id);
  const world=s=>D.worlds.find(w=>w.id===s.world);
  const lineage=(s,id)=>s.lineages.find(l=>l.id===id);
  const site=(s,id)=>s.sites.find(n=>n.id===id);
  const colony=(s,id)=>s.colonies.find(c=>c.site===id);
  const home=s=>s.colonies.filter(c=>c.site<10);
  const diversity=s=>new Set(s.colonies.map(c=>c.lineage)).size;
  const population=s=>s.colonies.reduce((a,c)=>a+c.population,0);
  function hash(text){let h=2166136261;for(const c of text){h^=c.charCodeAt(0);h=Math.imul(h,16777619);}return h>>>0||1;}
  function random(s){let x=s.rng;x^=x<<13;x^=x>>>17;x^=x<<5;s.rng=x>>>0;return s.rng/4294967296;}
  function log(s,text,type='note'){s.log.unshift({turn:s.turn,text,type});s.log=s.log.slice(0,100);}
  function change(s,amounts){for(const [k,v] of Object.entries(amounts))s.resources[k]=clamp(s.resources[k]+v,0,cap);}
  function afford(s,cost){return Object.entries(cost).every(([k,v])=>s.resources[k]>=v);}
  function pay(s,cost){if(!afford(s,cost))return false;change(s,Object.fromEntries(Object.entries(cost).map(([k,v])=>[k,-v])));return true;}
  function eventCost(s,cost){return Object.fromEntries(Object.entries(cost).map(([k,v])=>[k,Math.ceil(v*(has(s,'sensing')?.75:1))]));}
  function schedule(s){const options=D.events.filter(e=>e.min<=s.stage&&e.id!==s.lastEvent);s.nextEvent=options[Math.floor(random(s)*options.length)].id;s.eventAt=s.turn+6+Math.floor(random(s)*4);}
  function create({world:worldId='pelagos',seed='a-living-universe',difficulty='standard'}={}){
    if(!D.worlds.some(w=>w.id===worldId))worldId='pelagos';if(!['gentle','standard','severe'].includes(difficulty))difficulty='standard';
    seed=String(seed).slice(0,48)||'a-living-universe';
    const s={version:VERSION,world:worldId,seed,difficulty,rng:hash(seed+worldId),stage:0,turn:0,stageTurn:0,status:'playing',resources:{energy:48,material:38,insight:18},stability:76,oxygen:2,policy:'balanced',selected:0,tech:[],lineages:[{id:0,name:'First filament',parent:null,born:0,trait:'generalist',metabolism:'chemical'}],nextLineage:1,colonies:[{site:0,lineage:0,health:92,population:22,born:0}],sites:clone([...D.habitats,...D.stars]),missions:[],effects:[],pendingEvent:null,nextEvent:null,eventAt:0,lastEvent:null,log:[],history:[],offworldStreak:0,stats:{branches:0,settlements:1,losses:0,events:0,restorations:0}};
    for(const n of s.sites){n.nutrients=70+random(s)*25;n.gradient=Math.round(n.gradient*(.9+random(s)*.2)*100)/100;}
    log(s,'Warm water crosses mineral walls. A chemical lineage takes hold in the first pore.','milestone');schedule(s);return s;
  }
  function yields(s,c){
    const n=site(s,c.site),l=lineage(s,c.lineage),w=world(s);
    const chemical=s.effects.some(e=>e.kind==='chemical')?.45:1,light=s.effects.some(e=>e.kind==='light')?.35:1;
    let energy=l.metabolism==='light'?3.6*n.light*w.light*light:l.metabolism==='recycler'?2.2:2.7*n.gradient*w.energy*chemical*(has(s,'catalysis')?1.25:1);
    energy*=.5+Math.min(1,c.population/30)*.5;
    if(l.trait==='efficient')energy*=1.2;
    energy+=(has(s,'pumps')?1.5:0)-(.9+c.population*.013)-(has(s,'multicell')?.4:0);
    const suff=.35+n.nutrients/130;
    let material=(.9+n.gradient*.65)*w.material*suff;
    let insight=.6+(has(s,'heredity')?.2:0);
    let growth=(s.policy==='growth'?1.7:s.policy==='conserve'?.3:.95)*suff*(has(s,'multicell')?1.45:1);
    if(l.trait==='fast')growth*=1.35;if(['efficient','resilient'].includes(l.trait))growth*=.85;
    if(has(s,'armor'))growth-=.15;
    const symbiosis=has(s,'symbiosis')&&diversity(s)>=3;
    if(symbiosis){growth+=.3;material+=.25;}
    if(s.policy==='study'){insight+=1;growth*=.65;energy-=.45;}
    if(s.policy==='growth'){energy-=.5;material*=.85;}
    let damage=.5+n.stress*.65+w.stress+(l.trait==='fast'?.6:0)+(n.nutrients<20?1.2:0);
    if(s.difficulty==='gentle')damage*=.65;if(s.difficulty==='severe')damage*=1.35;
    if(l.trait==='heat'&&['vent','volcanic'].includes(n.kind))damage-=1.4;
    if(l.trait==='resilient')damage-=1.2;
    if(has(s,'membrane'))damage-=1.3;if(has(s,'armor'))damage-=1.4;
    if(l.metabolism==='chemical'&&s.oxygen>45&&!has(s,'oxygen'))damage+=(s.oxygen-45)*.06;
    if(s.stability<35)damage+=1.5;
    const repair=(s.policy==='conserve'?3.3:1)+(symbiosis?.5:0);
    return {energy,material,insight,growth,health:repair-Math.max(.15,damage)};
  }
  function forecast(s){const sum={energy:0,material:0,insight:1+(has(s,'heredity')?1:0),growth:0,health:0};for(const c of s.colonies){const y=yields(s,c);for(const k of Object.keys(sum))sum[k]+=y[k];}if(has(s,'regulation'))sum.energy-=1;return sum;}
  function goals(s){
    const checks=[
      [has(s,'catalysis'),has(s,'membrane'),s.resources.energy>=35&&s.resources.material>=25],
      [has(s,'heredity'),has(s,'pumps'),home(s).length>=3],
      [diversity(s)>=3,home(s).length>=5,has(s,'symbiosis')],
      [has(s,'cycles')&&has(s,'dormancy'),home(s).length>=7&&new Set(home(s).map(c=>site(s,c.site).kind)).size>=3,population(s)>=130,s.stability>=55],
      [has(s,'radiation')&&has(s,'arks'),s.colonies.filter(c=>c.site>=10).length>=3,s.offworldStreak>=5,diversity(s)>=3&&home(s).length>0]
    ];return checks[s.stage];
  }
  function ready(s){return s.status==='playing'&&!s.pendingEvent&&goals(s).every(Boolean);}
  function colonizeCost(s){const discount=has(s,'motility')?.7:1;return {energy:Math.ceil(20*discount),material:Math.ceil(24*discount)};}
  function launchCost(s){const discount=has(s,'navigation')?.8:1;return {energy:Math.ceil(55*discount),material:Math.ceil(50*discount),insight:Math.ceil(12*discount)};}
  function researchReason(s,id){const t=D.techs.find(t=>t.id===id);if(!t)return 'Unknown adaptation.';if(has(s,id))return 'Already developed.';if(t.stage>s.stage)return 'Available in a later epoch.';if(t.requires.some(id=>!has(s,id)))return 'Develop '+t.requires.filter(id=>!has(s,id)).map(id=>D.techs.find(t=>t.id===id).name).join(' and ')+'.';if(!afford(s,t.cost))return 'Gather more resources.';return '';}
  function prune(s){const dead=s.colonies.filter(c=>c.health<=0||c.population<1);for(const c of dead){log(s,'The colony at '+site(s,c.site).name+' was lost.','loss');s.stats.losses++;}s.colonies=s.colonies.filter(c=>c.health>0&&c.population>=1);if(!s.colonies.length&&!s.missions.length){s.status='lost';log(s,'The final living pattern has dispersed.','loss');}}
  function advance(s){
    s.turn++;
    const f=forecast(s);change(s,{energy:f.energy,material:f.material,insight:f.insight});
    for(const c of s.colonies){const n=site(s,c.site),l=lineage(s,c.lineage),y=yields(s,c);const starve=s.resources.energy<=0?(has(s,'dormancy')?3:6):0;c.health=clamp(c.health+y.health-starve);c.population=clamp(c.population+(starve?-1.5:y.growth),0,has(s,'multicell')?68:48);n.nutrients=clamp(n.nutrients-(c.population*.055)*(s.world==='nival'?.7:1)+(l.metabolism==='recycler'?2.8:0));}
    for(const n of s.sites)n.nutrients=clamp(n.nutrients+(has(s,'cycles')?1.6:.8));
    const photo=s.colonies.filter(c=>lineage(s,c.lineage).metabolism==='light').length;
    s.oxygen=clamp(s.oxygen+photo*.65-.12);
    const stressed=home(s).filter(c=>site(s,c.site).nutrients<25).length;
    s.stability=clamp(s.stability-.22-stressed*.45+(diversity(s)>=3?.28:0)+(has(s,'cycles')?1.5:0)+(has(s,'regulation')?2:0));
    for(const m of s.missions){m.remaining--;if(m.remaining===0){s.colonies.push({site:m.site,lineage:m.lineage,health:85,population:16,born:s.turn});s.stats.settlements++;log(s,'A seed ark has established life on '+site(s,m.site).name+'.','milestone');}}
    s.missions=s.missions.filter(m=>m.remaining>0);s.effects=s.effects.map(e=>({...e,remaining:e.remaining-1})).filter(e=>e.remaining>0);
    prune(s);
    if(s.stage===4&&s.colonies.filter(c=>c.site>=10).length>=3&&diversity(s)>=3&&home(s).length>0)s.offworldStreak++;else s.offworldStreak=0;
    if(s.turn>=s.eventAt&&s.status==='playing'){s.pendingEvent=s.nextEvent;log(s,D.events.find(e=>e.id===s.pendingEvent).name+' — a response is needed.','event');}
    return s;
  }
  function act(s,action,arg={}){
    if(s.status!=='playing')return {ok:false,error:'This journey has ended.'};
    if(s.pendingEvent)return {ok:false,error:'Resolve the environmental event first.'};
    let c=colony(s,s.selected),n=site(s,s.selected);
    const fail=error=>({ok:false,error});
    if(action==='study'){change(s,{insight:8});log(s,'A pattern is preserved. +8 insight.');}
    else if(action==='harvest'){
      if(!c)return fail('Select an occupied habitat.');if(n.nutrients<15)return fail('This habitat needs time to recover.');
      n.nutrients=clamp(n.nutrients-14);change(s,{energy:14,material:12});log(s,'Harvested resources from '+n.name+'; local nutrients fell by 14.');
    }else if(action==='repair'){
      if(!c)return fail('Select an occupied habitat.');if(!pay(s,{energy:10,material:8}))return fail('Repair needs 10 energy and 8 material.');c.health=clamp(c.health+30);log(s,'Repaired the colony at '+n.name+'.');
    }else if(action==='restore'){
      if(!c)return fail('Select an occupied habitat.');if(!pay(s,{energy:12,material:10}))return fail('Restoration needs 12 energy and 10 material.');n.nutrients=clamp(n.nutrients+35);s.stability=clamp(s.stability+8);s.stats.restorations++;log(s,'Restored nutrient flows at '+n.name+'. +8 stability.');
    }else if(action==='colonize'){
      if(!n||n.id>=10||n.stage>s.stage)return fail('This habitat is not accessible yet.');if(c)return fail('A colony already occupies this habitat.');if(s.stage<1)return fail('Complete the mineral cradle before expanding.');
      const source=arg.lineage===undefined?s.colonies.find(c=>c.population>=12):s.colonies.find(c=>c.lineage===arg.lineage&&c.population>=12);if(!source)return fail('The chosen lineage needs a source colony with 12 population.');
      if(!pay(s,colonizeCost(s)))return fail('Gather resources for colonization.');source.population-=4;s.colonies.push({site:n.id,lineage:source.lineage,health:82,population:12,born:s.turn});s.stats.settlements++;log(s,'A daughter colony settles in '+n.name+'.','milestone');
    }else if(action==='branch'){
      if(!has(s,'heredity')||!c)return fail('Select a colony after developing inheritance.');if(s.lineages.length>=24)return fail('The lineage archive is full.');
      const parent=lineage(s,c.lineage),met=D.metabolisms.find(m=>m.id===arg.metabolism),trait=D.traits.find(t=>t.id===arg.trait);
      if(!met||!trait)return fail('Select a metabolism and a trait.');if(met.requires&&!has(s,met.requires))return fail('Develop '+D.techs.find(t=>t.id===met.requires).name+' first.');if(parent.metabolism===met.id&&parent.trait===trait.id)return fail('Choose a different trait or metabolism to branch.');
      if(!pay(s,{insight:16,material:12,energy:10}))return fail('Branching needs 16 insight, 12 material, and 10 energy.');
      const id=s.nextLineage++;const names=['Aurea','Thalassa','Virelia','Nacre','Orison','Myra','Silex','Lumen','Coral','Halo','Echo','Astra'];const name=names[(id-1)%names.length]+(id>12?' '+Math.ceil(id/12):'');
      s.lineages.push({id,name,parent:parent.id,born:s.turn,metabolism:met.id,trait:trait.id});c.lineage=id;s.stats.branches++;log(s,name+' branches from '+parent.name+' as a '+met.name.toLowerCase()+'.','milestone');
    }else if(action==='research'){
      const reason=researchReason(s,arg.id);if(reason)return fail(reason);const t=D.techs.find(t=>t.id===arg.id);pay(s,t.cost);s.tech.push(t.id);log(s,t.name+' becomes part of the living system.','milestone');
    }else if(action==='launch'){
      if(s.stage!==4||!has(s,'arks'))return fail('Develop seed arks in the dispersal epoch.');if(!n||n.id<10||c||s.missions.some(m=>m.site===n.id))return fail('Select an unseeded neighboring world.');
      const source=arg.lineage===undefined?s.colonies[0]:s.colonies.find(c=>c.lineage===arg.lineage);if(!source)return fail('A living source colony of the chosen lineage is required.');
      if(!pay(s,launchCost(s)))return fail('Gather resources for a seed ark.');const duration=Math.max(2,n.distance-(has(s,'navigation')?2:0));s.missions.push({site:n.id,lineage:source.lineage,remaining:duration,total:duration});log(s,'A seed ark sets out for '+n.name+'.','milestone');
    }else if(action==='wait'){log(s,'The living system continues for another generation.');}
    else return fail('Unknown action.');
    advance(s);return {ok:true};
  }
  function resolve(s,choiceId){
    if(!s.pendingEvent||s.status!=='playing')return {ok:false,error:'No event is awaiting a response.'};
    const e=D.events.find(e=>e.id===s.pendingEvent),choice=e.choices.find(c=>c.id===choiceId);
    if(!choice)return {ok:false,error:'Unknown response.'};if(!pay(s,eventCost(s,choice.cost)))return {ok:false,error:'Not enough resources for this response.'};
    const hurt=amount=>{for(const c of s.colonies)c.health=clamp(c.health-amount*(has(s,'armor')?.65:1)*(lineage(s,c.lineage).trait==='resilient'?.65:1));};
    if(e.id==='flow'&&choiceId==='endure')s.effects.push({kind:'chemical',remaining:3});
    if(e.id==='heat'&&choiceId==='exploit'){change(s,{energy:22});hurt(12);}
    if(e.id==='bloom')change(s,choiceId==='material'?{material:22}:{insight:18});
    if(e.id==='parasite'&&choiceId==='adapt'){change(s,{insight:14});const c=colony(s,s.selected)||s.colonies[0];if(c){c.population=Math.max(0,c.population-5);c.health=clamp(c.health-8);}}
    if(e.id==='oxygen'){if(choiceId==='buffer')s.stability=clamp(s.stability+4);else{change(s,{insight:12});s.oxygen=clamp(s.oxygen+6);if(!has(s,'oxygen'))for(const c of s.colonies)if(lineage(s,c.lineage).metabolism==='chemical')c.health=clamp(c.health-10);}}
    if(e.id==='winter'&&choiceId==='endure')s.effects.push({kind:'light',remaining:3});
    if(e.id==='rift'&&choiceId==='hold'){change(s,{material:25});hurt(14);s.stability=clamp(s.stability-8);}
    if(e.id==='flare'&&choiceId==='dormant'){change(s,{insight:10});const loss=8/Math.max(1,s.colonies.length);for(const c of s.colonies)c.population=Math.max(1,c.population-loss);}
    log(s,e.name+': '+choice.name+'.','event');s.pendingEvent=null;s.lastEvent=e.id;s.stats.events++;prune(s);schedule(s);return {ok:true};
  }
  function ascend(s){if(!ready(s))return {ok:false,error:'Complete every epoch objective first.'};
    s.history.push({stage:s.stage,turn:s.turn,population:Math.round(population(s)),lineages:diversity(s)});
    if(s.stage===4){s.status='won';log(s,'Life now persists across four worlds. The universe holds more than one living shore.','milestone');return {ok:true};}
    s.stage++;s.stageTurn=s.turn;change(s,{energy:25,material:20,insight:12});log(s,'A new epoch: '+D.stages[s.stage].name+'.','milestone');schedule(s);return {ok:true};
  }
  function setPolicy(s,id){if(s.status!=='playing'||!['balanced','growth','conserve','study'].includes(id))return false;s.policy=id;return true;}
  function select(s,id){if(!site(s,id))return false;s.selected=id;return true;}
  function serialize(s){return JSON.stringify({game:'LUCA: A Living Universe',version:VERSION,state:s});}
  function deserialize(text){
    if(typeof text!=='string'||text.length>500000)throw Error('The save file is too large.');
    const wrapper=JSON.parse(text),s=wrapper.state;
    if(wrapper.game!=='LUCA: A Living Universe'||wrapper.version!==VERSION||!s||s.version!==VERSION)throw Error('This is not a compatible LUCA save.');
    const validNum=(v,min,max)=>typeof v==='number'&&Number.isFinite(v)&&v>=min&&v<=max;
    const known=(id,items)=>items.some(t=>t.id===id);
    if(!known(s.world,D.worlds)||!['standard','gentle','severe'].includes(s.difficulty)||!['playing','won','lost'].includes(s.status)||!Number.isInteger(s.stage)||!validNum(s.stage,0,4)||!Number.isInteger(s.turn)||!validNum(s.turn,0,1000000)||!validNum(s.stageTurn,0,s.turn)||!validNum(s.rng,0,4294967295)||typeof s.seed!=='string'||s.seed.length>48)throw Error('Invalid campaign settings.');
    if(!s.resources||!['energy','material','insight'].every(k=>validNum(s.resources[k],0,cap))||!validNum(s.stability,0,100)||!validNum(s.oxygen,0,100)||!['balanced','conserve','growth','study'].includes(s.policy))throw Error('Invalid resource data.');
    if(!Array.isArray(s.tech)||s.tech.length>D.techs.length||s.tech.some(id=>!known(id,D.techs))||new Set(s.tech).size!==s.tech.length)throw Error('Invalid adaptations.');
    if(!Array.isArray(s.lineages)||s.lineages.length<1||s.lineages.length>24||new Set(s.lineages.map(l=>l.id)).size!==s.lineages.length||!Number.isInteger(s.nextLineage)||s.nextLineage<1)throw Error('Invalid lineage archive.');
    for(const l of s.lineages)if(!Number.isInteger(l.id)||l.id<0||l.id>=s.nextLineage||typeof l.name!=='string'||l.name.length>60||!known(l.trait,D.traits)||!known(l.metabolism,D.metabolisms)||!validNum(l.born,0,s.turn)||(l.parent!==null&&!s.lineages.some(p=>p.id===l.parent&&p.id<l.id)))throw Error('Invalid lineage.');
    const sites=[...D.habitats,...D.stars];
    if(!Array.isArray(s.sites)||s.sites.length!==sites.length||!s.sites.every((n,i)=>n.id===sites[i].id&&validNum(n.nutrients,0,100)&&validNum(n.gradient,.1,3)))throw Error('Invalid habitat data.');
    // Restore authoritative display and rule data; saves contain only changing values.
    s.sites=s.sites.map((n,i)=>({...sites[i],nutrients:n.nutrients,gradient:n.gradient}));
    if(!known(s.selected,s.sites)||!Array.isArray(s.colonies)||s.colonies.length>14||new Set(s.colonies.map(c=>c.site)).size!==s.colonies.length)throw Error('Invalid colonies.');
    for(const c of s.colonies)if(!known(c.site,s.sites)||!known(c.lineage,s.lineages)||!validNum(c.health,0,100)||!validNum(c.population,0,68)||!validNum(c.born,0,s.turn))throw Error('Invalid colony.');
    if(!Array.isArray(s.missions)||s.missions.length>4||new Set(s.missions.map(m=>m.site)).size!==s.missions.length)throw Error('Invalid missions.');
    for(const m of s.missions)if(!known(m.site,D.stars)||colony(s,m.site)||!known(m.lineage,s.lineages)||!Number.isInteger(m.remaining)||!validNum(m.remaining,1,6)||!validNum(m.total,m.remaining,6))throw Error('Invalid mission.');
    if(!Array.isArray(s.effects)||s.effects.length>8||s.effects.some(e=>!['chemical','light'].includes(e.kind)||!validNum(e.remaining,1,3)))throw Error('Invalid environmental effect.');
    if((s.pendingEvent!==null&&!known(s.pendingEvent,D.events))||!known(s.nextEvent,D.events)||!validNum(s.eventAt,0,s.turn+10)||!validNum(s.offworldStreak,0,1000000))throw Error('Invalid event data.');
    if(!Array.isArray(s.log)||s.log.length>100||s.log.some(l=>typeof l.text!=='string'||l.text.length>500||!validNum(l.turn,0,s.turn)||!['note','event','loss','milestone'].includes(l.type)))throw Error('Invalid chronicle.');
    if(!Array.isArray(s.history)||s.history.length>5||s.history.some(h=>!validNum(h.stage,0,4)||!validNum(h.turn,0,s.turn)||!validNum(h.population,0,1000)||!validNum(h.lineages,0,24)))throw Error('Invalid history.');
    if(!s.stats||!['branches','settlements','losses','events','restorations'].every(k=>validNum(s.stats[k],0,1000000)))throw Error('Invalid campaign statistics.');
    return s;
  }
  const api={create,act,resolve,ascend,select,setPolicy,serialize,deserialize,forecast,goals,ready,researchReason,colonizeCost,launchCost,eventCost,afford,has,world,lineage,site,colony,diversity,population,home,cap};
  root.LucaModel=api;if(typeof module!=='undefined')module.exports=api;
})(typeof window!=='undefined'?window:globalThis);
