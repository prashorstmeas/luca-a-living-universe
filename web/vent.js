const el=id=>document.getElementById(id),canvas=el('habitat'),ctx=canvas.getContext('2d');
let state=VentModel.create(),paused=false,last=performance.now(),accumulator=0,lastFlow=1,oldDaughter=false,shownResult=false;
const reducedMotion=matchMedia('(prefers-reduced-motion: reduce)').matches;
const particles=Array.from({length:90},(_,i)=>({x:Math.sin(i*127.1)*.5+.5,y:Math.sin(i*311.7)*.5+.5,s:1+(i%3)*.6}));
function reset(){state=VentModel.create();paused=false;accumulator=0;lastFlow=1;oldDaughter=false;shownResult=false;el('permeability').value=55;el('growth').value=45;el('pause').textContent='PAUSE';el('result').hidden=true;notice('A new lineage. Gather resources and prepare for the flow change.');update();}
function notice(text){el('notice').textContent=text;}
el('permeability').oninput=e=>{state.permeability=Number(e.target.value);update();};
el('growth').oninput=e=>{state.growth=Number(e.target.value);update();};
el('pause').onclick=()=>{paused=!paused;el('pause').textContent=paused?'RESUME':'PAUSE';};
el('restart').onclick=reset;el('again').onclick=reset;
el('divide').onclick=()=>{if(VentModel.divide(state)){notice('Division succeeded. Keep both cells healthy while the daughter settles.');update();}};
function update(){
  for(const [key,label] of [['energy','energy'],['material','material'],['health','health']]){el(label).value=state[key];el(label+'-value').textContent=Math.floor(state[key])+' / 100';}
  el('permeability-value').textContent=state.permeability+'%';el('growth-value').textContent=state.growth+'% growth';
  const ready=state.energy>=55&&state.material>=60&&state.health>=65;
  el('divide').disabled=!ready||!!state.daughter||state.status!=='playing';
  el('requirements').textContent=state.daughter?'Daughter settling in the neighboring pore…':'Division needs 55 energy · 60 material · 65 integrity';
  el('clock').textContent=String(Math.floor(state.time/60)).padStart(2,'0')+':'+String(Math.floor(state.time%60)).padStart(2,'0');
  const until=Math.ceil(state.time%60<35?35-state.time%60:60-state.time%60+35);
  el('flow-label').textContent=state.flow<1?'VENT FLOW · LOW — '+Math.ceil(50-state.time%60)+'s TO RECOVERY':'VENT FLOW · STABLE — CHANGE IN '+until+'s';
  document.body.classList.toggle('low-flow',state.flow<1);
  el('objective-text').textContent=state.daughter?'Keep your daughter alive for 20 seconds. It needs at least 12 energy and 40 integrity to establish.':'Gather resources. Protect your membrane. Reproduce.';
  el('daughter-status').textContent=state.daughter?'DAUGHTER · '+Math.min(20,Math.floor(state.daughter.age))+'/20s\nEnergy '+Math.floor(state.daughter.energy)+' · Integrity '+Math.floor(state.daughter.health):'';
  if(state.flow!==lastFlow){notice(state.flow<1?'Vent flow has weakened. Protect your energy reserves and membrane.':'The vent is flowing again. Rebuild your reserves.');lastFlow=state.flow;}
  if(oldDaughter&&!state.daughter&&state.status==='playing')notice('The daughter membrane failed. Rebuild your reserves and try another division.');
  oldDaughter=!!state.daughter;
  if(state.status!=='playing'&&!shownResult){shownResult=true;const won=state.status==='won';el('result-kicker').textContent=won?'A LINEAGE TAKES HOLD':'THE CHEMISTRY FALLS SILENT';el('result-title').textContent=won?'One beginning. Two futures.':'A fragile boundary gives way.';el('result-copy').textContent=won?'Your daughter has established a living colony in the neighboring pore. You kept an emerging lineage alive for '+Math.floor(state.time)+' seconds. This is the first step toward a much longer evolutionary story.':'Your membrane lost integrity and its contents dispersed. Try allocating more resources to repair, or lowering permeability when damage outpaces maintenance.';el('result').hidden=false;el('again').focus();}
}
function draw(){
  const dpr=Math.min(devicePixelRatio||1,1.5),w=innerWidth,h=innerHeight;if(canvas.width!==Math.round(w*dpr)||canvas.height!==Math.round(h*dpr)){canvas.width=Math.round(w*dpr);canvas.height=Math.round(h*dpr);}ctx.setTransform(dpr,0,0,dpr,0,0);
  const bg=ctx.createLinearGradient(0,0,w,h);bg.addColorStop(0,'#020a11');bg.addColorStop(1,'#06363d');ctx.fillStyle=bg;ctx.fillRect(0,0,w,h);
  const small=w<800,cx=small?w*.56:w*.67,cy=small?290:h*.53,r=small?70:Math.min(w*.12,h*.19),t=reducedMotion?0:state.time;
  // Organic mineral walls around two communicating pores.
  function pore(x,y,size){ctx.beginPath();for(let i=0;i<=90;i++){const a=i/90*Math.PI*2,rr=size*(1.19+.055*Math.sin(a*7)+.035*Math.cos(a*13));const px=x+Math.cos(a)*rr,py=y+Math.sin(a)*rr;if(i===0)ctx.moveTo(px,py);else ctx.lineTo(px,py);}ctx.closePath();ctx.fillStyle='#031b25';ctx.fill();ctx.strokeStyle='#396369';ctx.lineWidth=22;ctx.stroke();ctx.strokeStyle='#163b46';ctx.lineWidth=15;ctx.stroke();ctx.strokeStyle='#63807855';ctx.lineWidth=1;ctx.stroke();}
  const dx=cx+r*1.65,dy=cy-r*1.05;
  ctx.strokeStyle='#244e53';ctx.lineWidth=42;ctx.beginPath();ctx.moveTo(cx,cy);ctx.lineTo(dx,dy);ctx.stroke();ctx.strokeStyle='#041e28';ctx.lineWidth=23;ctx.stroke();pore(cx,cy,r*1.2);pore(dx,dy,r*.67);
  ctx.save();ctx.beginPath();ctx.rect(small?0:w*.34,95,w,h);ctx.clip();
  for(const p of particles){const px=p.x*w,py=((p.y*h-t*(12+state.flow*18))%h+h)%h;ctx.fillStyle=state.flow<1?'#d0ae6c66':'#85dec978';ctx.beginPath();ctx.arc(px,py,p.s,0,Math.PI*2);ctx.fill();}
  ctx.restore();
  function cell(x,y,size,health,seed){const pulse=1+Math.sin(t*1.5+seed)*.018;ctx.save();ctx.translate(x,y);ctx.scale(pulse,1/pulse);const glow=ctx.createRadialGradient(0,0,1,0,0,size*1.5);glow.addColorStop(0,'#5bce9d20');glow.addColorStop(.65,'#2b9e7b16');glow.addColorStop(1,'#2b9e7b00');ctx.fillStyle=glow;ctx.fillRect(-size*1.5,-size*1.5,size*3,size*3);ctx.beginPath();for(let j=0;j<=100;j++){const a=j/100*Math.PI*2,rr=size*(1+.025*Math.sin(a*5+t*.6+seed));const x=Math.cos(a)*rr,y=Math.sin(a)*rr;if(!j)ctx.moveTo(x,y);else ctx.lineTo(x,y);}ctx.closePath();ctx.fillStyle='#123f4070';ctx.fill();ctx.strokeStyle=health<30?'#e9a078':'#a1edc7';ctx.lineWidth=1.5+health/55;ctx.shadowColor=health<30?'#e99755':'#78f0bd';ctx.shadowBlur=12;ctx.stroke();ctx.shadowBlur=0;ctx.strokeStyle='#71cfa245';ctx.lineWidth=8*state.permeability/100;ctx.stroke();for(let k=0;k<23;k++){const a=k*2.399+seed,rr=size*.7*Math.sqrt(k/23);ctx.fillStyle=k%4===0?'#e8c689aa':'#83bdaaa0';ctx.beginPath();ctx.arc(Math.cos(a+t*.035)*rr,Math.sin(a+t*.035)*rr,1.6+k%3,0,Math.PI*2);ctx.fill();}ctx.strokeStyle='#c3dfac99';ctx.lineWidth=1.5;ctx.beginPath();for(let j=0;j<65;j++){const x=(j/64-.5)*size,y=Math.sin(j*.25+t*.3)*size*.12;if(j===0)ctx.moveTo(x,y);else ctx.lineTo(x,y);}ctx.stroke();ctx.restore();}
  cell(cx,cy,r*(.53+state.material/600),state.health,0);
  if(state.daughter){const f=state.daughter.progress,ease=f*f*(3-2*f);cell(cx+(dx-cx)*ease,cy+(dy-cy)*ease,r*.34,state.daughter.health,3);}
  ctx.font='9px sans-serif';ctx.textAlign='center';ctx.fillStyle='#a4c7c3';ctx.fillText('PORE 01 / ANCESTRAL COLONY',cx,cy+r*1.65);ctx.fillStyle=state.daughter?'#bdebd4':'#71979b';ctx.fillText(state.daughter?'PORE 02 / SETTLING':'PORE 02 / UNCOLONIZED',dx,dy-r*.98);
}
function frame(now){const dt=Math.min((now-last)/1000,.25);last=now;if(!paused&&!document.hidden&&state.status==='playing'){accumulator+=dt;while(accumulator>=.1){VentModel.step(state,.1);accumulator-=.1;}}update();draw();requestAnimationFrame(frame);}
document.addEventListener('visibilitychange',()=>{last=performance.now();accumulator=0;});
requestAnimationFrame(frame);
