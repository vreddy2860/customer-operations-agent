import { createRequire } from 'node:module';
import { spawnSync } from 'node:child_process';
import { readFileSync,writeFileSync,mkdirSync } from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
const root=process.cwd();
const require=createRequire(path.join(root,'.local/browser-tests/package.json'));
const { chromium }=require('playwright');
const live=JSON.parse(readFileSync('.local/interview-results/latest-live.json','utf8'));
const fixtures=live.fixtures;
if(!fixtures)throw new Error('Run the live application checks to create dedicated fixtures first.');
const sf=process.env.SUPPORT_SF_BIN||path.join(root,'.local/salesforce/node_modules/.bin/sf');
const org=process.env.SUPPORT_ORG_ALIAS||'customer-ops';
const env={...process.env,PATH:path.join(root,'.local/tools/node/bin')+':'+path.dirname(sf)+':'+process.env.PATH,SF_DISABLE_TELEMETRY:'true'};
const dir=path.join(root,'.local/interview-results',live.runId,'browser');mkdirSync(dir,{recursive:true});
const report={kind:'real Salesforce UI in Chrome',testDoubles:false,startedAt:new Date().toISOString(),checks:[]};
let browser,page;
function sanitize(value){return String(value).replace(/https?:\/\/[^\s"')]+/g,raw=>{try{const u=new URL(raw);return u.origin+u.pathname;}catch{return '[URL]';}});}
function save(){writeFileSync(path.join(dir,'report.json'),JSON.stringify(report,null,2));writeFileSync('.local/interview-results/latest-browser.json',JSON.stringify(report,null,2));}
async function check(name,fn){
 console.log('RUN '+name);
 try{const evidence=await fn();report.checks.push({name,status:'PASS',evidence});console.log('PASS '+name);}
 catch(error){report.checks.push({name,status:'FAIL',error:sanitize(error.message)});console.log('FAIL '+name+': '+sanitize(error.message));await page?.screenshot({path:path.join(dir,'failure-'+report.checks.length+'.png'),fullPage:true}).catch(()=>{});}
 save();
}
async function visible(locator){await locator.waitFor({state:'visible',timeout:90000});return locator;}
async function choose(label,option){await page.getByRole('combobox',{name:label,exact:true}).click();await page.getByRole('option',{name:option,exact:true}).click();}
async function prepareAndConfirm(previewText){
 await page.getByRole('button',{name:'Prepare change preview',exact:true}).click();
 const preview=page.locator('.preview').filter({hasText:previewText}).first();await visible(preview);
 await preview.getByRole('button',{name:'Confirm this change',exact:true}).click();
 await preview.waitFor({state:'detached',timeout:60000});
}
function verify(name,body){
 const file=path.join(dir,name+'.apex');
 writeFileSync(file,body+"\nSystem.debug(LoggingLevel.ERROR,'BROWSER_RESULT='+JSON.serialize(result));\n");
 const execution=spawnSync(sf,['apex','run','--file',file,'--target-org',org,'--json'],{env,encoding:'utf8',timeout:120000,maxBuffer:4*1024*1024});
 writeFileSync(path.join(dir,name+'.receipt.json'),execution.stdout || '{}');
 const receipt=JSON.parse(execution.stdout);if(!receipt.result?.success)throw new Error(receipt.result?.exceptionMessage || receipt.result?.compileProblem || 'Record verification failed');
 const line=receipt.result.logs.split('\n').find(line=>line.includes('|USER_DEBUG|')&&line.includes('BROWSER_RESULT='));return JSON.parse(line.split('BROWSER_RESULT=')[1]);
}
try{
 browser=await chromium.launch({channel:'chrome',headless:true});
 const context=await browser.newContext({viewport:{width:1500,height:1100},locale:'en-US',timezoneId:'America/Los_Angeles'});
 page=await context.newPage();page.setDefaultTimeout(20000);page.setDefaultNavigationTimeout(90000);
 await check('Open deployed unified LWC workspace',async()=>{
  const response=spawnSync(sf,['org','open','--target-org',org,'--path','lightning/n/Support_Workspace','--url-only','--json'],{env,encoding:'utf8'});
  const url=JSON.parse(response.stdout).result.url;
  await page.goto(url,{waitUntil:'domcontentloaded',timeout:90000});
  await visible(page.getByRole('heading',{name:'Resolve with context.',exact:true}));
  report.url=new URL('/lightning/n/Support_Workspace',page.url()).href;
  return {url:report.url};
 });
 await check('LWC selects real customer and shows ingested Data 360 profile',async()=>{
  await page.getByLabel('Search account, case number or subject',{exact:true}).fill(fixtures.browserCaseLabel);
  await page.getByRole('button',{name:'Find cases',exact:true}).click();
  await page.getByRole('button').filter({hasText:fixtures.browserCaseLabel}).first().click();
  await visible(page.getByRole('heading',{name:fixtures.browserCaseLabel,exact:true}));
  await visible(page.getByText('PROFILE-001',{exact:true}));await visible(page.getByText('Premium',{exact:true}));
  await page.screenshot({path:path.join(dir,'selected-case.png'),fullPage:true});
  return {caseId:fixtures.browserCaseId,profileId:'PROFILE-001',tier:'Premium'};
 });
 await check('LWC invokes actual Prompt Builder and displays source-linked draft',async()=>{
  await page.getByRole('button',{name:'Retrieve references',exact:true}).click();
  await visible(page.getByRole('button',{name:'Draft a response',exact:true}).first());
  await page.getByRole('button',{name:'Draft a response',exact:true}).first().click();
  await visible(page.locator('.draft .text'));
  const text=await page.locator('.draft .text').innerText();assert.ok(text.length>40);assert.ok(text.includes(fixtures.guideName));
  await visible(page.getByRole('link',{name:new RegExp('Source: '+fixtures.guideName)}));
  return {guide:fixtures.guideName,version:fixtures.guideVersion,text};
 });
 await check('Browser confirms a Flow-prepared case note and verifies CRM',async()=>{
  await choose('Action','Add support note');
  await page.getByLabel('Support note or handoff reason',{exact:true}).fill('Browser-confirmed interview support note');
  await prepareAndConfirm('Browser-confirmed interview support note');
  return verify('note',`Case record=[SELECT Description FROM Case WHERE Id='${fixtures.browserCaseId}'];System.assert(record.Description.contains('Browser-confirmed interview support note'));Map<String,Object> result=new Map<String,Object>{'noteSaved'=>true};`);
 });
 await check('Browser confirms an allowed case status update',async()=>{
  await choose('Action','Change case status');await choose('New status','Working');await prepareAndConfirm('Working');
  return verify('status',`Case record=[SELECT Status FROM Case WHERE Id='${fixtures.browserCaseId}'];System.assertEquals('Working',record.Status);Map<String,Object> result=new Map<String,Object>{'status'=>record.Status};`);
 });
 await check('Browser appointment requires confirmation and saves the exact slot',async()=>{
  await choose('Action','Book support appointment');
  const label=await page.evaluate(value=>new Date(value).toLocaleString(),fixtures.browserSlotStart);
  await page.getByRole('combobox',{name:'Available slot (your browser timezone)',exact:true}).click();
  await page.getByRole('option',{name:label+' (1 available)',exact:true}).click();await prepareAndConfirm('Book case');
  return verify('booking',`Support_Appointment__c appointment=[SELECT Id,Slot__c,Status__c FROM Support_Appointment__c WHERE Case__c='${fixtures.browserCaseId}' LIMIT 1];System.assertEquals('${fixtures.browserSlotId}',String.valueOf(appointment.Slot__c));System.assertEquals('Scheduled',appointment.Status__c);Map<String,Object> result=new Map<String,Object>{'appointmentId'=>appointment.Id,'slotId'=>appointment.Slot__c,'status'=>appointment.Status__c};`);
 });
 await check('Browser confirms human escalation as an open request',async()=>{
  await choose('Action','Request human handoff');
  await page.getByLabel('Support note or handoff reason',{exact:true}).fill('Browser escalation for specialist review');await prepareAndConfirm('Browser escalation for specialist review');
  return verify('handoff',`Handoff_Request__c handoff=[SELECT Id,Status__c,Reason__c FROM Handoff_Request__c WHERE Case__c='${fixtures.browserCaseId}' LIMIT 1];System.assertEquals('Open',handoff.Status__c);Map<String,Object> result=new Map<String,Object>{'handoffId'=>handoff.Id,'status'=>handoff.Status__c,'reason'=>handoff.Reason__c};`);
 });
 await check('Embedded LWC chat executes live Agentforce with shared context',async()=>{
  await page.getByLabel('Message',{exact:true}).fill('Summarize this selected case and its actual Data 360 support tier and product. Make no changes.');
  await page.getByRole('button',{name:'Send to Agentforce',exact:true}).click();
  await visible(page.locator('.transcript article').filter({hasText:'Agent'}).last());
  const transcript=await page.locator('.transcript').innerText();assert.ok(/Premium/i.test(transcript));assert.ok(/NS-100/i.test(transcript));
  await page.screenshot({path:path.join(dir,'completed-workflow.png'),fullPage:true});return {text:transcript};
 });
 await context.storageState({path:'.local/interview-browser-state.json'});
} catch(error){report.error=sanitize(error.message);console.log('BROWSER RUN ERROR '+report.error);}
finally{await browser?.close();report.finishedAt=new Date().toISOString();report.summary={passed:report.checks.filter(x=>x.status==='PASS').length,failed:report.checks.filter(x=>x.status==='FAIL').length};save();console.log(JSON.stringify(report.summary));if(report.summary.failed||report.error)process.exitCode=1;}
