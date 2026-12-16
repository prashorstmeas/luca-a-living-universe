/* Resource units and rates are game abstractions, not measured biochemistry. */
(function(root){
  const clamp=(n,min=0,max=100)=>Math.max(min,Math.min(max,n));
  function create(){return {time:0,energy:55,material:25,health:85,permeability:55,growth:45,flow:1,status:'playing',daughter:null,births:0};}
  function divide(s){
    if(s.status!=='playing'||s.daughter||s.energy<55||s.material<60||s.health<65)return false;
    s.energy-=28;s.material-=38;s.health-=12;s.births++;s.daughter={age:0,energy:24,health:70,progress:0};return true;
  }
  function step(s,dt){
    if(s.status!=='playing')return s;
    dt=clamp(dt,0,.25);s.time+=dt;
    // A low-flow disturbance recurs every 60 seconds, first arriving at 35 s.
    const phase=s.time%60;s.flow=phase>=35&&phase<50?.38:1;
    const p=s.permeability/100,g=s.growth/100;
    const harvest=5.5*p*s.flow;
    const repair=(1-g)*2.5;
    s.energy=clamp(s.energy+(harvest-.7-.8*repair-.9*g)*dt);
    s.material=clamp(s.material+(4.2*p*s.flow*g-.35*p-.18*repair)*dt);
    const damage=.35+p*p*1.1+(s.flow<1?.5:0)+(s.energy<5?3:0);
    s.health=clamp(s.health+(repair-damage)*dt);
    if(s.daughter){const d=s.daughter;d.age+=dt;d.progress=clamp(d.age/12,0,1);d.energy=clamp(d.energy+(3.8*p*s.flow-.8-.8*(1-g))*dt);d.health=clamp(d.health+((1-g)*2.2-.4-p*p*.9+(d.energy<3?-3:0))*dt);if(d.health<=0){s.daughter=null;}else if(d.age>=20&&d.energy>=12&&d.health>=40&&s.health>=20){s.status='won';}}
    if(s.health<=0)s.status='lost';
    return s;
  }
  root.VentModel={create,divide,step};
})(typeof window!=='undefined'?window:globalThis);
