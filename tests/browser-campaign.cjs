const {chromium}=require(process.env.LUCA_PLAYWRIGHT_PATH || 'playwright');
const assert=require('node:assert/strict');
(async()=>{
const browser=await chromium.launch({headless:true,...(process.env.LUCA_BROWSER_CHANNEL?{channel:process.env.LUCA_BROWSER_CHANNEL}:{})});const page=await browser.newPage({viewport:{width:1440,height:1080}});const errors=[];page.on('pageerror',e=>errors.push(e.message));
await page.goto(process.env.LUCA_TEST_URL || 'http://localhost:8000/',{waitUntil:'networkidle'});await page.locator('#begin').click();await page.locator('#start-playing').click();
let seen=new Set();
for(let i=0;i<220;i++){
 const plan=await page.evaluate(()=>{
  const s=JSON.parse(localStorage.getItem('luca.universe.v1')).state,M=LucaModel,D=LucaData;
  if(s.status!=='playing')return {type:s.status};
  if(s.pendingEvent){const e=D.events.find(e=>e.id===s.pendingEvent);return {type:'event',id:e.choices.find(c=>M.afford(s,M.eventCost(s,c.cost))).id};}
  if(M.ready(s))return {type:'ascend'};
  const weak=s.colonies.reduce((a,b)=>a.health<b.health?a:b),policy=weak.health<75?'conserve':s.stage>=3?'growth':'balanced';
  const common={policy,stage:s.stage};
  if(weak.health<35&&M.afford(s,{energy:10,material:8}))return {...common,type:'repair',site:weak.site};
  const needed=[['catalysis','membrane'],['heredity','pumps','armor'],['photosynthesis','recycling','symbiosis'],['cycles','dormancy'],['radiation','arks']][s.stage].filter(id=>!M.has(s,id));
  const research=needed.find(id=>!M.researchReason(s,id));if(research)return {...common,type:'research',id:research};
  const count=s.stage>=3?7:s.stage===2?5:s.stage===1?3:1;
  if(M.home(s).length<count&&M.afford(s,M.colonizeCost(s))){const n=s.sites.find(n=>n.id<10&&n.stage<=s.stage&&!M.colony(s,n.id));if(n)return {...common,type:'colonize',site:n.id,lineage:0};}
  if(s.stage>=2&&M.diversity(s)<3&&M.afford(s,{energy:10,material:12,insight:16})){const cs=s.colonies.filter(c=>c.lineage===0);if(cs.length>=2)return {...common,type:'branch',site:cs.at(-1).site,trait:M.diversity(s)===1?'resilient':'efficient',metabolism:M.diversity(s)===1&&M.has(s,'photosynthesis')?'light':M.diversity(s)===2&&M.has(s,'recycling')?'recycler':'chemical'};}
  if(s.stage===4&&M.has(s,'arks')&&M.afford(s,M.launchCost(s))){const n=D.stars.find(n=>!M.colony(s,n.id)&&!s.missions.some(m=>m.site===n.id));if(n&&s.colonies.filter(c=>c.site>=10).length+s.missions.length<3)return {...common,type:'launch',site:n.id,lineage:0};}
  if(s.stability<58&&M.afford(s,{energy:12,material:10}))return {...common,type:'restore',site:weak.site};
  if(s.resources.energy<30||s.resources.material<30){const c=s.colonies.find(c=>M.site(s,c.site).nutrients>=35);if(c)return {...common,type:'harvest',site:c.site};}
  return {...common,type:needed.length&&s.resources.insight<100?'study':'wait'};
 });
 if(plan.type==='won'){console.log('PASS full campaign won through browser interactions.');break;}if(plan.type==='lost')throw Error('Campaign lost');
 if(plan.type==='event'){await page.locator('#event-'+plan.id).click();continue;}
 if(plan.type==='ascend'){await page.locator('#ascend').click();if(await page.locator('#continue-epoch').count())await page.locator('#continue-epoch').click();continue;}
 if(!seen.has(plan.stage)){seen.add(plan.stage);console.log('Playing epoch',plan.stage+1);if(plan.stage===2||plan.stage===4)await page.screenshot({path:require('node:path').join(require('node:os').tmpdir(),'luca-epoch-'+plan.stage+'.png'),fullPage:true});}
 await page.locator('#policy').selectOption(plan.policy);
 if(plan.site!==undefined){if(!(await page.locator('#site-'+plan.site).count()))await page.locator(plan.site<10?'#map-home':'#map-stars').click();await page.locator('#site-'+plan.site).click();}
 if(plan.type==='research')await page.locator('#tech-'+plan.id).click();
 else if(plan.type==='wait')await page.locator('#wait').click();
 else{await page.locator('#action-'+plan.type).click();if(plan.type==='branch'){await page.locator('#branch-metabolism').selectOption(plan.metabolism);await page.locator('#branch-trait').selectOption(plan.trait);await page.locator('#confirm-branch').click();}if(plan.type==='colonize'||plan.type==='launch'){await page.locator('#source-lineage').selectOption(String(plan.lineage));await page.locator('#confirm-source').click();}}
}
assert.equal(await page.evaluate(()=>JSON.parse(localStorage.getItem('luca.universe.v1')).state.status),'won');
await page.screenshot({path:require('node:path').join(require('node:os').tmpdir(),'luca-campaign-ending.png'),fullPage:true});
await page.locator('#review-ending').click();
const downloadPromise=page.waitForEvent('download');await page.locator('#export').click();const download=await downloadPromise;assert.match(download.suggestedFilename(),/luca-universe-generation-/);console.log('PASS portable save download.');
await page.reload({waitUntil:'networkidle'});await page.locator('#continue').click();assert.match(await page.locator('#dialog-title').innerText(),/Life has more than one home/);console.log('PASS completed campaign resumes to ending.');
await page.locator('#review-ending').click();await page.setViewportSize({width:390,height:844});assert.equal(await page.evaluate(()=>document.documentElement.scrollWidth),390);await page.screenshot({path:require('node:path').join(require('node:os').tmpdir(),'luca-mobile-final.png'),fullPage:true});
assert.deepEqual(errors,[]);console.log('PASS no page errors and no mobile overflow.');await browser.close();
})().catch(e=>{console.error(e);process.exit(1);});
