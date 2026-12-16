(function (root) {
  'use strict';
  const worlds = [
    {id:'pelagos',name:'Pelagos',tag:'THE OCEAN CRADLE',star:'A quiet yellow star',color:'#79dccc',sea:'#113c5e',land:'#737763',energy:1,material:1,stress:0,light:1,description:'Deep oceans, temperate shores, and mineral-rich vents. A forgiving place to begin.',advantage:'Balanced nutrients and chemical energy',challenge:'Rising oxygen will challenge vent specialists'},
    {id:'cinder',name:'Cinder',tag:'THE VOLCANIC WORLD',star:'An amber dwarf',color:'#e9b176',sea:'#303d54',land:'#ad7150',energy:1.25,material:1.2,stress:1.5,light:.8,description:'Restless geology fills dark seas with energy. Strong membranes help life endure the heat.',advantage:'+25% chemical energy · +20% materials',challenge:'Higher environmental damage · less sunlight'},
    {id:'nival',name:'Nival',tag:'THE ICEBOUND OCEAN',star:'A pale, distant sun',color:'#afcde9',sea:'#203a55',land:'#a4c0cb',energy:.85,material:.9,stress:.5,light:1.3,description:'An ocean beneath an icy surface. Scarce nutrients reward patience, recycling, and the sunlit margins.',advantage:'+30% sunlight yield · slower nutrient depletion',challenge:'Lower vent output and building materials'}
  ];
  const stages = [
    {name:'The mineral cradle',short:'CHEMISTRY',scale:'MICROMETERS',title:'Give chemistry a boundary.',text:'Capture chemical energy and develop catalysts and a membrane. Each action advances one generation.',goals:['Develop mineral catalysis','Develop a lipid boundary','Hold 35 energy and 25 material'],hint:'Study the pore to earn insight. Develop catalysts and a membrane in Adaptations, then conserve your resources.'},
    {name:'A pattern that persists',short:'FIRST CELLS',scale:'MICROMETERS → MILLIMETERS',title:'Let one beginning become many.',text:'Establish heredity and autonomous energy coupling, then colonize three mineral pores.',goals:['Develop template inheritance','Develop ion coupling','Occupy three habitats'],hint:'Develop inheritance and ion coupling, select an empty accessible habitat, and colonize it.'},
    {name:'The branching world',short:'EVOLUTION',scale:'MILLIMETERS → KILOMETERS',title:'Diversity becomes a strategy.',text:'Different habitats reward different ways of living. Branch three surviving lineages and build a cooperative network.',goals:['Sustain three distinct lineages','Occupy five habitats','Develop symbiosis'],hint:'Branch a colony into a new lineage. Sunlit habitats favor phototrophs; detritivores recycle depleted habitats.'},
    {name:'A planet alive',short:'BIOSPHERE',scale:'PLANETARY',title:'Become part of the climate.',text:'Life changes the world it inhabits. Complete ecological cycles, maintain climate stability, and spread across seven habitats.',goals:['Develop nutrient cycling and dormancy','Occupy seven habitats across three habitat types','Reach 130 total population','Keep stability at 55 or above'],hint:'Restore depleted habitats and adapt anaerobes as oxygen rises. Nutrient cycling and diversified habitats stabilize the world.'},
    {name:'Beyond the first ocean',short:'DISPERSAL',scale:'LIGHT-YEARS',title:'Carry a living world into the dark.',text:'Choose dispersal adaptations, send seed arks, and sustain life on three other worlds for five generations.',goals:['Develop radiation protection and seed arks','Establish three offworld colonies','Sustain them for five generations','Preserve three living lineages and a home colony'],hint:'Select an unseeded star on the map. Launch an ark and protect the home biosphere while the journey completes.'}
  ];
  const techs = [
    {id:'catalysis',name:'Mineral catalysis',stage:0,icon:'◇',cost:{insight:12,material:8},requires:[],description:'Mineral surfaces accelerate useful reactions. All chemical energy yield rises by 25%.'},
    {id:'membrane',name:'Lipid boundary',stage:0,icon:'◯',cost:{insight:14,energy:12},requires:[],description:'Retain useful compounds. Habitat damage falls by 1.3 per generation.'},
    {id:'heredity',name:'Template inheritance',stage:1,icon:'⌁',cost:{insight:20,material:14},requires:['catalysis','membrane'],description:'Preserve useful patterns across generations. Unlocks branching lineages and +1 insight per generation.'},
    {id:'pumps',name:'Ion coupling',stage:1,icon:'⇄',cost:{insight:20,energy:18},requires:['membrane'],description:'Couple gradients to useful work. +1.5 energy per colony and access to distant habitats.'},
    {id:'photosynthesis',name:'Light harvesting',stage:1,icon:'☼',cost:{insight:22,material:12},requires:['heredity'],description:'Unlock phototroph lineages. Productive in light, poor in the deep; they gradually increase environmental oxygen.'},
    {id:'armor',name:'Reinforced envelopes',stage:1,icon:'⬡',cost:{insight:16,material:18},requires:['membrane'],description:'Reduce environmental damage by 1.4. Slower growth: −0.15 population per colony per generation.'},
    {id:'oxygen',name:'Oxidative defenses',stage:2,icon:'✧',cost:{insight:24,energy:15},requires:['heredity'],description:'Prevent oxygen damage to chemotrophic lineages and reduce oxygen-event losses.'},
    {id:'symbiosis',name:'Symbiotic networks',stage:2,icon:'⋈',cost:{insight:28,material:24},requires:['heredity','pumps'],description:'Shared resources raise each colony’s growth and repair when three lineages coexist.'},
    {id:'motility',name:'Directed movement',stage:2,icon:'↗',cost:{insight:20,energy:20},requires:['pumps'],description:'Colonization costs 30% less, making it easier to spread existing lineages into new habitats.'},
    {id:'recycling',name:'Detrital metabolism',stage:2,icon:'⟳',cost:{insight:22,material:16},requires:['heredity'],description:'Unlock detritivore lineages, which recover nutrients while living on organic leftovers.'},
    {id:'multicell',name:'Cellular cooperation',stage:2,icon:'❉',cost:{insight:32,material:25},requires:['symbiosis'],description:'+20 habitat carrying capacity and +45% base growth. Supporting larger bodies costs +0.4 energy per colony.'},
    {id:'cycles',name:'Nutrient cycling',stage:3,icon:'↻',cost:{insight:35,material:25},requires:['symbiosis'],description:'Habitats recover nutrients twice as quickly and the biosphere gains +1.5 stability per generation.'},
    {id:'dormancy',name:'Dormant propagules',stage:3,icon:'◌',cost:{insight:30,energy:20},requires:['heredity'],description:'Survive lean generations. Halve starvation damage and enable interstellar seed arks.'},
    {id:'sensing',name:'Environmental sensing',stage:3,icon:'◎',cost:{insight:26,energy:18},requires:['symbiosis'],description:'Reveal the next environmental event and reduce emergency event costs by 25%.'},
    {id:'regulation',name:'Ecosystem regulation',stage:3,icon:'≈',cost:{insight:35,material:25},requires:['cycles'],description:'+2 climate stability per generation. Strong climate regulation requires +1 energy per generation.'},
    {id:'radiation',name:'Radiation shielding',stage:4,icon:'✺',cost:{insight:40,material:30},requires:['dormancy'],description:'Protect reproductive material in space and enable offworld colonies.'},
    {id:'arks',name:'Seed arks',stage:4,icon:'↟',cost:{insight:45,energy:40,material:35},requires:['radiation','dormancy'],description:'Unlock directed seeding of neighboring worlds. A speculative far-future extension of the campaign.'},
    {id:'navigation',name:'Long-range navigation',stage:4,icon:'⌖',cost:{insight:35,energy:35},requires:['arks'],description:'Reduce travel time by two generations and launch costs by 20%.'}
  ];
  const traits = [
    {id:'generalist',name:'Generalist',text:'Balanced growth across habitats.',color:'#a6dfb9'},
    {id:'heat',name:'Thermotolerant',text:'Less damage in vents and volcanic habitats.',color:'#e8ab75'},
    {id:'efficient',name:'Efficient',text:'+20% energy yield, −15% growth.',color:'#b4cef2'},
    {id:'fast',name:'Rapid replicator',text:'+35% growth, +0.6 damage per generation.',color:'#e1bdde'},
    {id:'resilient',name:'Resilient',text:'−1.2 damage, −15% growth.',color:'#d2cf9c'}
  ];
  const metabolisms = [
    {id:'chemical',name:'Chemotroph',requires:null,text:'Harvest chemical gradients; strong in mineral vents.'},
    {id:'light',name:'Oxygenic phototroph',requires:'photosynthesis',text:'Harvest light and release oxygen; strong in shallows, but oxygen changes the biosphere.'},
    {id:'recycler',name:'Detritivore',requires:'recycling',text:'Recycle nutrients; steady yield in depleted habitats.'}
  ];
  const habitats = [
    {id:0,name:'The first pore',kind:'vent',x:.39,y:.57,stage:0,gradient:1.2,light:.05,stress:1},
    {id:1,name:'Iron cathedral',kind:'vent',x:.23,y:.38,stage:1,gradient:1.4,light:0,stress:1.4},
    {id:2,name:'The mixing chamber',kind:'vent',x:.56,y:.39,stage:1,gradient:1.1,light:.1,stress:.8},
    {id:3,name:'Sulfur gardens',kind:'abyss',x:.2,y:.73,stage:2,gradient:1.2,light:0,stress:1.6},
    {id:4,name:'The quiet shelf',kind:'shelf',x:.68,y:.61,stage:2,gradient:.8,light:.7,stress:.8},
    {id:5,name:'Sunlit shoals',kind:'shore',x:.77,y:.32,stage:2,gradient:.45,light:1.5,stress:1.1},
    {id:6,name:'Tidal labyrinth',kind:'shore',x:.48,y:.19,stage:2,gradient:.7,light:1.2,stress:1.5},
    {id:7,name:'The inland sea',kind:'shelf',x:.45,y:.8,stage:3,gradient:.65,light:1.1,stress:.6},
    {id:8,name:'Basalt frontier',kind:'volcanic',x:.84,y:.78,stage:3,gradient:1.65,light:.3,stress:2.2},
    {id:9,name:'Polar refuge',kind:'ice',x:.14,y:.17,stage:3,gradient:.85,light:.5,stress:1.4}
  ];
  const stars = [
    {id:10,name:'Aster',kind:'world',x:.25,y:.26,stage:4,gradient:1,light:1,stress:1,distance:3},
    {id:11,name:'Vesper',kind:'world',x:.69,y:.26,stage:4,gradient:1.4,light:.7,stress:1.5,distance:5},
    {id:12,name:'Iris',kind:'world',x:.78,y:.67,stage:4,gradient:.8,light:1.4,stress:1,distance:4},
    {id:13,name:'Morrow',kind:'world',x:.3,y:.78,stage:4,gradient:1,light:.9,stress:1.3,distance:6}
  ];
  const events = [
    {id:'flow',name:'The vent falls quiet',text:'A mineral channel is closing. Chemical energy yield will fall for three generations.',min:0,kind:'chemical',choices:[{id:'buffer',name:'Open a reserve channel',text:'Spend 15 material to prevent the shortage.',cost:{material:15}},{id:'endure',name:'Endure the low flow',text:'Chemical energy falls 55% for three generations.',cost:{}}]},
    {id:'heat',name:'A pulse from below',text:'Hot fluid reaches the occupied habitats. This pulse can be sheltered against or turned into energy.',min:0,kind:'heat',choices:[{id:'shelter',name:'Reinforce the boundaries',text:'Spend 16 energy; no damage.',cost:{energy:16}},{id:'exploit',name:'Harvest the surge',text:'+22 energy, but every colony loses up to 12 integrity.',cost:{}}]},
    {id:'bloom',name:'An unexpected abundance',text:'Fresh mineral surfaces carry a brief opportunity. Choose what your lineage preserves.',min:0,kind:'gift',choices:[{id:'material',name:'Build reserves',text:'+22 material.',cost:{}},{id:'insight',name:'Preserve a useful pattern',text:'+18 insight.',cost:{}}]},
    {id:'parasite',name:'A copying parasite',text:'A parasitic replicator competes for the colony’s resources.',min:1,kind:'parasite',choices:[{id:'isolate',name:'Isolate the affected pore',text:'Spend 14 material to protect the network.',cost:{material:14}},{id:'adapt',name:'Let selection respond',text:'+14 insight, −5 population and −8 integrity in the selected colony.',cost:{}}]},
    {id:'oxygen',name:'A changing atmosphere',text:'Reactive chemistry is spreading through the water. Oxidative defenses protect chemical specialists.',min:2,kind:'oxygen',choices:[{id:'buffer',name:'Buffer the local chemistry',text:'Spend 18 energy; gain 4 stability.',cost:{energy:18}},{id:'accept',name:'Allow the transition',text:'+12 insight and +6 oxygen; unprotected chemotrophs lose 10 integrity.',cost:{}}]},
    {id:'winter',name:'The long dimming',text:'Aerosols veil the star. Photosynthetic energy will fall for three generations.',min:2,kind:'light',choices:[{id:'reserves',name:'Support the sunlit habitats',text:'Spend 18 material to avoid the loss.',cost:{material:18}},{id:'endure',name:'Rely on other metabolisms',text:'Light energy falls 65% for three generations.',cost:{}}]},
    {id:'rift',name:'The seafloor opens',text:'New geology threatens established habitats while exposing rich minerals.',min:3,kind:'rift',choices:[{id:'disperse',name:'Disperse into sheltered pores',text:'Spend 20 energy and 10 material; no damage.',cost:{energy:20,material:10}},{id:'hold',name:'Hold the habitat',text:'+25 material; colonies lose 14 integrity and stability falls by 8.',cost:{}}]},
    {id:'flare',name:'A stellar flare',text:'A burst of stellar radiation tests the resilience of the living network.',min:4,kind:'flare',choices:[{id:'shield',name:'Power the shields',text:'Spend 25 energy to protect every colony.',cost:{energy:25}},{id:'dormant',name:'Enter protective dormancy',text:'Lose 8 population in total; gain 10 insight.',cost:{}}]}
  ];
  root.LucaData={worlds,stages,techs,traits,metabolisms,habitats,stars};
  root.LucaData.events=events;
  if(typeof module!=='undefined')module.exports=root.LucaData;
})(typeof window!=='undefined'?window:globalThis);
