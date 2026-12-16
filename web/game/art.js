(function(root){
  'use strict';
  const cache=new Map(),stars=Array.from({length:180},(_,i)=>({x:fract(Math.sin(i*17.13)*4738.23),y:fract(Math.sin(i*81.77+5)*9831.44),r:.3+fract(Math.sin(i*97.2)*983.2)*1.1}));
  function fract(x){return x-Math.floor(x);}
  function hash(x,y,z){return fract(Math.sin(x*127.1+y*311.7+z*74.7)*43758.5453);}
  function noise(x,y,z){const ix=Math.floor(x),iy=Math.floor(y),iz=Math.floor(z);let u=fract(x),v=fract(y),w=fract(z);u=u*u*(3-2*u);v=v*v*(3-2*v);w=w*w*(3-2*w);let sum=0;for(let a=0;a<2;a++)for(let b=0;b<2;b++)for(let c=0;c<2;c++)sum+=hash(ix+a,iy+b,iz+c)*(a?u:1-u)*(b?v:1-v)*(c?w:1-w);return sum;}
  function fbm(x,y,z){return noise(x,y,z)*.57+noise(x*2.1,y*2.1,z*2.1)*.28+noise(x*4.2,y*4.2,z*4.2)*.15;}
  const rgb=hex=>[1,3,5].map(i=>parseInt(hex.slice(i,i+2),16));
  function planet(world){
    if(cache.has(world.id))return cache.get(world.id);
    const canvas=document.createElement('canvas'),size=320;canvas.width=size;canvas.height=size;const context=canvas.getContext('2d'),image=context.createImageData(size,size),sea=rgb(world.sea),land=rgb(world.land);
    for(let y=0;y<size;y++)for(let x=0;x<size;x++){const nx=(x-size/2)/(size*.48),ny=(size/2-y)/(size*.48),r2=nx*nx+ny*ny;if(r2>=1)continue;const nz=Math.sqrt(1-r2);const height=fbm(nx*4.3+7,ny*4.3+3,nz*4.3),cloud=fbm(nx*8+3,ny*8,nz*8+2);const shore=Math.max(0,Math.min(1,(height-.53)*35));const light=Math.max(.012,nx*-.65+ny*.4+nz*.55),rim=Math.pow(1-nz,3.3),cover=Math.max(0,Math.min(.75,(cloud-.58)*5));const i=(y*size+x)*4;
      for(let k=0;k<3;k++){let color=sea[k]*(1-shore)+land[k]*shore;color=color*(1-cover)+[185,200,205][k]*cover;color=color*(light*1.3+.03);color+=[18,65,95][k]*rim*Math.max(0,nx*-.7+ny*.4+.2);image.data[i+k]=Math.min(255,color);}image.data[i+3]=Math.round(Math.min(1,(1-r2)*200)*255);
    }context.putImageData(image,0,0);cache.set(world.id,canvas);return canvas;
  }
  function fit(canvas){const dpr=Math.min(devicePixelRatio||1,1.5),rect=canvas.getBoundingClientRect();const w=Math.round(rect.width),h=Math.round(rect.height);if(canvas.width!==Math.round(w*dpr)||canvas.height!==Math.round(h*dpr)){canvas.width=Math.round(w*dpr);canvas.height=Math.round(h*dpr);}const ctx=canvas.getContext('2d');ctx.setTransform(dpr,0,0,dpr,0,0);return {ctx,w,h};}
  function thumb(canvas,world){const {ctx,w,h}=fit(canvas);ctx.clearRect(0,0,w,h);ctx.drawImage(planet(world),0,0,w,h);}
  function background(canvas,world,time,reduced){const {ctx,w,h}=fit(canvas);ctx.fillStyle='#07161b';ctx.fillRect(0,0,w,h);const cx=w*.83,cy=h*.27,r=Math.min(520,w*.4);const glow=ctx.createRadialGradient(cx-r*.2,cy,0,cx,cy,r*1.6);glow.addColorStop(0,'#294b563b');glow.addColorStop(1,'#07161b00');ctx.fillStyle=glow;ctx.fillRect(0,0,w,h);for(const star of stars){ctx.globalAlpha=.18+star.r*.3;ctx.fillStyle='#d6e3d5';ctx.beginPath();ctx.arc(star.x*w,star.y*h,star.r,0,Math.PI*2);ctx.fill();}ctx.globalAlpha=.85;ctx.drawImage(planet(world),cx-r,cy-r+(reduced?0:Math.sin(time*.00015)*5),r*2,r*2);ctx.globalAlpha=1;}
  function atlas(canvas,s,view,time,reduced){
    const {ctx,w,h}=fit(canvas);ctx.clearRect(0,0,w,h);if(!s)return;const t=reduced?0:time*.001,D=root.LucaData,M=root.LucaModel,world=M.world(s);const nodes=view==='stars'?D.stars:D.habitats;
    if(s.stage>=2||view==='stars'){ctx.globalAlpha=view==='stars'?.5:.14;const size=view==='stars'?Math.min(w,h)*.27:Math.min(w,h)*.92;ctx.drawImage(planet(world),(w-size)/2,(h-size)/2,size,size);ctx.globalAlpha=1;}
    ctx.strokeStyle='#5e8a7a24';ctx.lineWidth=1;
    for(const n of nodes){if(view==='stars'){ctx.beginPath();ctx.moveTo(w*.5,h*.5);ctx.lineTo(n.x*w,n.y*h);ctx.stroke();}else for(const other of nodes){if(other.id<=n.id||Math.hypot(n.x-other.x,n.y-other.y)>.39)continue;ctx.beginPath();ctx.moveTo(n.x*w,n.y*h);ctx.bezierCurveTo(n.x*w,other.y*h,other.x*w,n.y*h,other.x*w,other.y*h);ctx.stroke();}}
    if(view==='home'&&s.stage<2){for(const n of nodes.filter(n=>n.stage<=1)){ctx.save();ctx.translate(n.x*w,n.y*h-7);ctx.beginPath();for(let i=0;i<=60;i++){const a=i/60*Math.PI*2,r=37+Math.sin(a*7+n.id)*4+Math.cos(a*11)*2;if(!i)ctx.moveTo(Math.cos(a)*r,Math.sin(a)*r*.8);else ctx.lineTo(Math.cos(a)*r,Math.sin(a)*r*.8);}ctx.closePath();ctx.strokeStyle='#345553';ctx.lineWidth=10;ctx.stroke();ctx.strokeStyle='#6a88704d';ctx.lineWidth=1;ctx.stroke();ctx.restore();}}
    for(let i=0;i<45;i++){const x=stars[i].x*w,y=(stars[i].y*h+t*(view==='stars'?1:6))%h;ctx.globalAlpha=.08+stars[i].r*.15;ctx.fillStyle=view==='stars'?'#dbd7ac':'#add7be';ctx.beginPath();ctx.arc(x,y,stars[i].r,0,Math.PI*2);ctx.fill();}ctx.globalAlpha=1;
    for(const c of s.colonies){const n=nodes.find(n=>n.id===c.site);if(!n)continue;const trait=D.traits.find(t=>t.id===M.lineage(s,c.lineage).trait),x=n.x*w,y=n.y*h-7,r=22+Math.min(12,c.population/5);const g=ctx.createRadialGradient(x,y,1,x,y,r*2);g.addColorStop(0,trait.color+'24');g.addColorStop(1,trait.color+'00');ctx.fillStyle=g;ctx.fillRect(x-r*2,y-r*2,r*4,r*4);ctx.beginPath();ctx.ellipse(x,y,r*(1+Math.sin(t+n.id)*.035),r*.85,0,0,Math.PI*2);ctx.strokeStyle=trait.color+'30';ctx.lineWidth=1;ctx.stroke();}
    if(view==='stars'){ctx.font='8px system-ui';ctx.textAlign='center';ctx.fillStyle='#cbdcc0';ctx.fillText(world.name.toUpperCase(),w*.5,h*.5+Math.min(w,h)*.16);for(const mission of s.missions){const n=D.stars.find(n=>n.id===mission.site),p=1-mission.remaining/mission.total;const x=(.5+(n.x-.5)*p)*w,y=(.5+(n.y-.5)*p)*h;ctx.fillStyle='#eed1a1';ctx.beginPath();ctx.arc(x,y,3,0,Math.PI*2);ctx.fill();}}
  }
  root.LucaArt={thumb,background,atlas};
})(window);
