@IsTest
private class CustomerOperationsAdaptersTest {
    @TestSetup static void fixtures() {
        Account account=new Account(Name='Adapter Unit Customer',AccountNumber='NS-ADAPTER-001');insert as system account;
        Contact contact=new Contact(LastName='Adapter Contact',AccountId=account.Id,Email='adapter@example.test');insert as system contact;
        insert as system new List<Case>{
            new Case(Subject='Adapter unit case',AccountId=account.Id,ContactId=contact.Id,Description='NS-100 power failure',Status='New',Origin='Web'),
            new Case(Subject='Adapter second case',AccountId=account.Id,ContactId=contact.Id,Status='New',Origin='Web')};
        insert as system new Support_Guide__c(Product__c='NS-100',Issue_Tag__c='power',Content__c='Inspect the LED.',Version__c='1.0',External_Key__c='NS-ADAPTER-GUIDE');
    }
    private static Id caseId() { return [SELECT Id FROM Case WHERE Subject='Adapter unit case' LIMIT 1].Id; }
    private static Id guideId() { return [SELECT Id FROM Support_Guide__c WHERE External_Key__c='NS-ADAPTER-GUIDE' LIMIT 1].Id; }
    private static Support_Data360_Config__mdt config() {
        return new Support_Data360_Config__mdt(Enabled__c=true,Profile_Object__c='Unit_Profile__dll',
            Profile_Id_Field__c='profile_id__c',Account_Field__c='account_number__c',Email_Field__c='email__c',
            Tier_Field__c='tier__c',Product_Field__c='product__c',Updated_Field__c='updated__c');
    }
    private class QueryDouble implements SupportData360Controller.QueryGateway {
        String sql;Integer count=0;Integer rowCount=1;Boolean fail=false;
        public Map<String,Object> query(String sql) {
            this.sql=sql;count++;
            if(fail)throw new AdapterTestException('Test-only transport failure');
            List<Object> rows=new List<Object>();
            for(Integer i=0;i<rowCount;i++)rows.add(new List<Object>{'TEST-ONLY-PROFILE','Premium','NS-100','2026-11-27T12:00:00Z'});
            return new Map<String,Object>{'data'=>rows,'metadata'=>new Map<String,Object>{
                'profile_id'=>new Map<String,Object>{'placeInOrder'=>0},'support_tier'=>new Map<String,Object>{'placeInOrder'=>1},
                'product'=>new Map<String,Object>{'placeInOrder'=>2},'updated_at'=>new Map<String,Object>{'placeInOrder'=>3}}};
        }
    }
    private class DraftDouble implements SupportGroundedDraftController.DraftGenerator {
        Id actualCase;Id actualGuide;Integer calls=0;
        public String generate(Id caseId,Id guideId){actualCase=caseId;actualGuide=guideId;calls++;return 'TEST-ONLY generated response';}
    }
    private class AgentDouble implements SupportAgentChatController.AgentGateway {
        Integer calls=0;String message;String previousSession;String format='envelope';
        public Map<String,Object> invoke(String message,String sessionId){
            calls++;this.message=message;previousSession=sessionId;
            if(format=='plain')return new Map<String,Object>{'response'=>'TEST-ONLY plain response'};
            if(format=='empty')return new Map<String,Object>();
            if(format=='map')return new Map<String,Object>{'agentResponse'=>new Map<String,Object>{'value'=>JSON.serialize(new Map<String,Object>{'message'=>'TEST-ONLY map response'})}};
            return new Map<String,Object>{'sessionId'=>'test-only-session','agentResponse'=>JSON.serialize(new Map<String,Object>{'value'=>new Map<String,Object>{'message'=>'TEST-ONLY agent reply'}})};
        }
    }
    private class AdapterTestException extends Exception {}
    @IsTest static void profileQueryIsScopedAndPreservesSource() {
        QueryDouble gateway=new QueryDouble();SupportData360Controller.gateway=gateway;SupportData360Controller.configOverride=config();
        Map<String,Object> result=SupportData360Controller.loadProfile(caseId());
        System.assertEquals('CONNECTED',result.get('state'));System.assertEquals('TEST-ONLY-PROFILE',result.get('profileId'));
        System.assertEquals('Unit_Profile__dll',result.get('sourceObject'));
        System.assert(gateway.sql.contains('"account_number__c" = \'NS-ADAPTER-001\''));
        System.assert(gateway.sql.contains('LOWER("email__c") = \'adapter@example.test\''));System.assert(gateway.sql.endsWith('LIMIT 2'));
    }
    @IsTest static void profileMissingAmbiguousAndFailureNeverInventEnrichment() {
        QueryDouble gateway=new QueryDouble();SupportData360Controller.gateway=gateway;SupportData360Controller.configOverride=config();
        gateway.rowCount=0;Map<String,Object> missing=SupportData360Controller.loadProfile(caseId());
        System.assertEquals('NOT_FOUND',missing.get('state'));System.assertEquals(false,missing.containsKey('tier'));
        gateway.rowCount=2;Map<String,Object> ambiguous=SupportData360Controller.loadProfile(caseId());
        System.assertEquals('AMBIGUOUS',ambiguous.get('state'));System.assertEquals(false,ambiguous.containsKey('profileId'));
        gateway.fail=true;Map<String,Object> failed=SupportData360Controller.loadProfile(caseId());
        System.assertEquals('UNAVAILABLE',failed.get('state'));System.assertEquals(false,failed.containsKey('tier'));
    }
    @IsTest static void disabledProfileConnectionDoesNotCallTransport() {
        QueryDouble gateway=new QueryDouble();SupportData360Controller.gateway=gateway;
        Support_Data360_Config__mdt disabled=config();disabled.Enabled__c=false;SupportData360Controller.configOverride=disabled;
        System.assertEquals('SETUP_REQUIRED',SupportData360Controller.loadProfile(caseId()).get('state'));System.assertEquals(0,gateway.count);
    }
    @IsTest static void invalidConfiguredSqlIdentifierIsRejectedBeforeQuery() {
        QueryDouble gateway=new QueryDouble();SupportData360Controller.gateway=gateway;
        Support_Data360_Config__mdt invalid=config();invalid.Profile_Object__c='Unit__dll WHERE 1=1';SupportData360Controller.configOverride=invalid;
        System.assertEquals('UNAVAILABLE',SupportData360Controller.loadProfile(caseId()).get('state'));System.assertEquals(0,gateway.count);
    }
    @IsTest static void profileSqlLiteralsAreEscaped() {
        Id accountId=[SELECT AccountId FROM Case WHERE Id=:caseId()].AccountId;
        update as system new Account(Id=accountId,AccountNumber='NS-TEST\'X');
        QueryDouble gateway=new QueryDouble();SupportData360Controller.gateway=gateway;SupportData360Controller.configOverride=config();
        SupportData360Controller.loadProfile(caseId());System.assert(gateway.sql.contains('NS-TEST\'\'X'));
    }
    @IsTest static void missingCrmLinkDoesNotQueryAnotherCustomer() {
        Id selected=caseId();update as system new Case(Id=selected,ContactId=null);
        QueryDouble gateway=new QueryDouble();SupportData360Controller.gateway=gateway;SupportData360Controller.configOverride=config();
        System.assertEquals('MISSING_LINK',SupportData360Controller.loadProfile(selected).get('state'));System.assertEquals(0,gateway.count);
    }
    @IsTest static void draftReceivesExactAuthorizedRecordsAndReturnsTheirEvidence() {
        DraftDouble generator=new DraftDouble();SupportGroundedDraftController.generator=generator;
        Map<String,Object> result=SupportGroundedDraftController.generateDraft(caseId(),guideId());
        System.assertEquals(caseId(),generator.actualCase);System.assertEquals(guideId(),generator.actualGuide);
        System.assertEquals(guideId(),result.get('guideId'));System.assertEquals('1.0',result.get('version'));
        System.assertEquals('TEST-ONLY generated response',result.get('text'));
    }
    @IsTest static void missingGuideFailsBeforeGeneration() {
        DraftDouble generator=new DraftDouble();SupportGroundedDraftController.generator=generator;
        Boolean rejected=false;try{SupportGroundedDraftController.generateDraft(caseId(),null);}catch(Exception e){rejected=true;}
        System.assert(rejected);System.assertEquals(0,generator.calls);
    }
    @IsTest static void chatBindsSessionToCaseAndCarriesConversationId() {
        AgentDouble gateway=new AgentDouble();SupportAgentChatController.gateway=gateway;
        Id selected=caseId();Id conversation=SupportAgentChatController.startConversation(selected);
        System.assertEquals('TEST-ONLY agent reply',SupportAgentChatController.sendMessage(conversation,selected,'Summarize this case'));
        System.assert(gateway.message.contains(String.valueOf(selected)));
        SupportAgentChatController.sendMessage(conversation,selected,'Continue');System.assertEquals('test-only-session',gateway.previousSession);
        System.assertEquals(2,gateway.calls);
    }
    @IsTest static void caseSwitchAndEmptyMessageCannotReuseConversation() {
        AgentDouble gateway=new AgentDouble();SupportAgentChatController.gateway=gateway;
        Id selected=caseId();Id conversation=SupportAgentChatController.startConversation(selected);
        Id other=[SELECT Id FROM Case WHERE Subject='Adapter second case' LIMIT 1].Id;
        Boolean rejected=false;try{SupportAgentChatController.sendMessage(conversation,other,'Wrong case');}catch(Exception e){rejected=true;}
        System.assert(rejected);rejected=false;
        try{SupportAgentChatController.sendMessage(conversation,selected,'  ');}catch(Exception e){rejected=true;}
        System.assert(rejected);System.assertEquals(0,gateway.calls);
    }
    @IsTest static void inaccessibleCrmCaseNeverReachesAnyExternalProvider() {
        Id selected=caseId();Id guide=guideId();
        Id profile=[SELECT Id FROM Profile WHERE Name='Minimum Access - Salesforce' LIMIT 1].Id;
        User denied=new User(LastName='Northstar Adapter Denied',Alias='nsdeny',Email='denied@example.test',Username='ns-adapter-denied-'+System.now().getTime()+'@example.test',ProfileId=profile,TimeZoneSidKey='America/Los_Angeles',LocaleSidKey='en_US',EmailEncodingKey='UTF-8',LanguageLocaleKey='en_US');insert as system denied;
        QueryDouble query=new QueryDouble();DraftDouble generator=new DraftDouble();AgentDouble agent=new AgentDouble();
        SupportData360Controller.gateway=query;SupportData360Controller.configOverride=config();SupportGroundedDraftController.generator=generator;SupportAgentChatController.gateway=agent;
        System.runAs(denied){
            Boolean rejected=false;try{SupportData360Controller.loadProfile(selected);}catch(Exception e){rejected=true;}System.assert(rejected);
            rejected=false;try{SupportGroundedDraftController.generateDraft(selected,guide);}catch(Exception e){rejected=true;}System.assert(rejected);
            rejected=false;try{SupportAgentChatController.startConversation(selected);}catch(Exception e){rejected=true;}System.assert(rejected);
        }
        System.assertEquals(0,query.count);System.assertEquals(0,generator.calls);System.assertEquals(0,agent.calls);
    }

    @IsTest static void promptProviderContractUsesExactTemplateInputNames() {
        ConnectApi.EinsteinPromptTemplateGenerationsInput input=SupportGroundedDraftController.buildInput(caseId(),guideId());
        System.assertEquals(false,input.isPreview);
        System.assertEquals('PromptBuilderPreview',input.additionalConfig.applicationName);
        System.assertEquals(String.valueOf(caseId()),((Map<String,String>)input.inputParams.get('Input:supportCase').value).get('id'));
        System.assertEquals(String.valueOf(guideId()),((Map<String,String>)input.inputParams.get('Input:guide').value).get('id'));
        System.assertEquals(2,input.inputParams.size());
    }
    @IsTest static void chatHandlesSupportedTextFormatsWithoutInventingSuccess() {
        AgentDouble gateway=new AgentDouble();SupportAgentChatController.gateway=gateway;
        Id selected=caseId();Id conversation=SupportAgentChatController.startConversation(selected);
        gateway.format='plain';System.assertEquals('TEST-ONLY plain response',SupportAgentChatController.sendMessage(conversation,selected,'Read context'));
        gateway.format='map';System.assertEquals('TEST-ONLY map response',SupportAgentChatController.sendMessage(conversation,selected,'Read context'));
        gateway.format='empty';System.assert(SupportAgentChatController.sendMessage(conversation,selected,'Read context').contains('no displayable text'));
    }
    @IsTest static void agentProfileAndDraftActionsReturnEvidenceAndErrors() {
        QueryDouble query=new QueryDouble();SupportData360Controller.gateway=query;SupportData360Controller.configOverride=config();
        SupportData360Action.Input profile=new SupportData360Action.Input();profile.caseId=caseId();
        SupportData360Action.Output result=SupportData360Action.execute(new List<SupportData360Action.Input>{profile})[0];
        System.assertEquals(true,result.isSuccess);System.assert(result.recordsJson.contains('TEST-ONLY-PROFILE'));
        System.assertEquals(false,SupportData360Action.execute(new List<SupportData360Action.Input>{profile,profile})[0].isSuccess);
        profile.caseId=null;System.assertEquals(false,SupportData360Action.execute(new List<SupportData360Action.Input>{profile})[0].isSuccess);
        System.assertEquals(0,SupportData360Action.execute(null).size());
        DraftDouble generator=new DraftDouble();SupportGroundedDraftController.generator=generator;
        SupportDraftAction.Input draft=new SupportDraftAction.Input();draft.caseId=caseId();draft.guideId=guideId();
        SupportDraftAction.Output response=SupportDraftAction.execute(new List<SupportDraftAction.Input>{draft})[0];
        System.assertEquals(true,response.isSuccess);System.assert(response.recordsJson.contains(String.valueOf(guideId())));
        System.assertEquals(false,SupportDraftAction.execute(new List<SupportDraftAction.Input>{draft,draft})[0].isSuccess);
        draft.guideId=null;System.assertEquals(false,SupportDraftAction.execute(new List<SupportDraftAction.Input>{draft})[0].isSuccess);
        System.assertEquals(0,SupportDraftAction.execute(null).size());
    }

    @IsTest static void emptyProviderResultsFailInsteadOfReportingGeneratedSuccess() {
        Boolean rejected=false;
        try{SupportAgentChatController.requireAgentResult(new List<Invocable.Action.Result>());}catch(Exception e){rejected=true;}
        System.assert(rejected,'No native agent result must be an explicit failure.');
        rejected=false;
        try{SupportGroundedDraftController.requireGeneration(new ConnectApi.EinsteinPromptTemplateGenerationsRepresentation());}catch(Exception e){rejected=true;}
        System.assert(rejected,'No generation must never be presented as a real generated draft.');
    }
}
