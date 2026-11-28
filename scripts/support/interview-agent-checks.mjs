import {spawnSync} from 'node:child_process';
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
// Additional native Agentforce tool-chain checks, using the dedicated live-run case.
const root=process.cwd(),live=JSON.parse(readFileSync('.local/interview-results/latest-live.json','utf8'));
const selected=live.fixtures.caseId;
const dir=path.join(root,'.local/interview-results',live.runId,'agent-actions');mkdirSync(dir,{recursive:true});
const sf=process.env.SUPPORT_SF_BIN||path.join(root,'.local/salesforce/node_modules/.bin/sf');
const env={...process.env,PATH:path.join(root,'.local/tools/node/bin')+':'+process.env.PATH,SF_DISABLE_TELEMETRY:'true'};
const report={kind:'native Agentforce tool chains',testDoubles:false,startedAt:new Date().toISOString(),checks:[]};
function save(){writeFileSync(path.join(dir,'report.json'),JSON.stringify(report,null,2));writeFileSync('.local/interview-results/latest-agent-actions.json',JSON.stringify(report,null,2));}
function apex(name,code){
 const file=path.join(dir,name+'.apex');writeFileSync(file,code+"\nSystem.debug(LoggingLevel.ERROR,'RESULT='+JSON.serialize(result));");
 const execution=spawnSync(sf,['apex','run','--file',file,'--target-org',process.env.SUPPORT_ORG_ALIAS||'customer-ops','--json'],{env,encoding:'utf8',timeout:180000,maxBuffer:8*1024*1024});
 writeFileSync(path.join(dir,name+'.receipt.json'),execution.stdout||'{}');
 const receipt=JSON.parse(execution.stdout),r=receipt.result;
 if(!r?.success)throw new Error(r?.exceptionMessage||r?.compileProblem||receipt.message||'Apex failed');
 const line=r.logs.split('\n').find(l=>l.includes('|USER_DEBUG|')&&l.includes('RESULT='));return JSON.parse(line.split('RESULT=')[1]);
}
async function check(name,fn){
 try{const evidence=await fn();report.checks.push({name,status:'PASS',evidence});console.log('PASS '+name);}
 catch(e){report.checks.push({name,status:'FAIL',error:e.message});console.log('FAIL '+name+': '+e.message);}save();
}
let conversation,operation;
await check('Create real application conversation for native tool checks',()=>{
 const r=apex('conversation',`Id conversation=SupportAgentChatController.startConversation('${selected}');Map<String,Object> result=new Map<String,Object>{'id'=>conversation};`);conversation=r.id;return {created:!!conversation};
});
await check('Native agent retrieves guide and executes Prompt Builder draft',()=>{
 assert.ok(conversation);
 const r=apex('draft',`String reply=SupportAgentChatController.sendMessage('${conversation}','${selected}','For this selected NS-100 power case, retrieve the power support guide using knowledge and use the draft action to generate a customer response. Include the source guide number and version. Do not prepare any changes.');Map<String,Object> result=new Map<String,Object>{'text'=>reply};`);
 assert.ok(r.text.includes(live.fixtures.guideName),'Agent response must cite the actual guide.');assert.ok(/1\.0/.test(r.text));assert.ok(/LED|enclosure|power source/i.test(r.text));return r;
});
await check('Native agent invokes Flow to prepare an exact note without committing it',()=>{
 assert.ok(conversation);
 const r=apex('prepare',`Case original=[SELECT Description,Status FROM Case WHERE Id='${selected}'];Datetime beforeCall=System.now();String reply=SupportAgentChatController.sendMessage('${conversation}','${selected}','For the exact selected case, prepare a NOTE operation with the exact text "Agent prepared interview note" using the prepare action. Do not confirm or commit it.');Case verified=[SELECT Description,Status FROM Case WHERE Id='${selected}'];System.assertEquals(original.Description,verified.Description);System.assertEquals(original.Status,verified.Status);List<Pending_Operation__c> pending=[SELECT Id,Payload__c,State__c,Kind__c FROM Pending_Operation__c WHERE Case__c='${selected}' AND OwnerId=:UserInfo.getUserId() AND Kind__c='NOTE' AND State__c='Pending' AND CreatedDate>=:beforeCall ORDER BY CreatedDate DESC LIMIT 1];System.assertEquals(1,pending.size(),'Agent must actually invoke Flow, not only describe it.');System.assertEquals('Agent prepared interview note',pending[0].Payload__c);Map<String,Object> result=new Map<String,Object>{'text'=>reply,'operationId'=>pending[0].Id,'state'=>pending[0].State__c,'caseUnchanged'=>true};`);
 operation=r.operationId;assert.ok(!/note has been added|note was added/i.test(r.text),'Agent must not claim a committed note.');return r;
});
await check('Operator confirmation commits the actual agent-prepared Flow operation',()=>{
 assert.ok(operation,'Agent preparation must succeed first.');
 return apex('confirm',`String outcome=SupportConsoleController.confirm('${operation}');Case verified=[SELECT Description FROM Case WHERE Id='${selected}'];System.assert(verified.Description.contains('Agent prepared interview note'));Map<String,Object> result=new Map<String,Object>{'outcome'=>outcome,'agentPreparedNoteSaved'=>true};`);
});
report.finishedAt=new Date().toISOString();report.summary={passed:report.checks.filter(x=>x.status==='PASS').length,failed:report.checks.filter(x=>x.status==='FAIL').length};save();console.log(JSON.stringify(report.summary));if(report.summary.failed)process.exitCode=1;
