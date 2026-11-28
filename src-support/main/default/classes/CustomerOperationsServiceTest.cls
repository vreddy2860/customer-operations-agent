@IsTest
private class CustomerOperationsServiceTest {
    @TestSetup
    static void fixtures() {
        Id profileId = [SELECT Id FROM Profile WHERE Name='Minimum Access - Salesforce' LIMIT 1].Id;
        List<User> users = new List<User>();
        for (String name : new List<String>{'NorthstarUnitOperator','NorthstarUnitOther','NorthstarUnitDenied'}) {
            users.add(new User(LastName=name, Alias=name.right(8), Email=name+'@example.test',
                Username=name+'-'+UserInfo.getOrganizationId()+'-'+System.now().getTime()+'@example.test',
                ProfileId=profileId, TimeZoneSidKey='America/Los_Angeles', LocaleSidKey='en_US',
                EmailEncodingKey='UTF-8', LanguageLocaleKey='en_US'));
        }
        insert as system users;
        Id permissionId = [SELECT Id FROM PermissionSet WHERE Name='Customer_Operations_Support' LIMIT 1].Id;
        insert as system new List<PermissionSetAssignment>{
            new PermissionSetAssignment(AssigneeId=users[0].Id,PermissionSetId=permissionId),
            new PermissionSetAssignment(AssigneeId=users[1].Id,PermissionSetId=permissionId)};
        System.runAs(users[0]) {
            Account account = new Account(Name='Northstar Unit Customer',AccountNumber='NS-UNIT-001');
            insert as system account;
            Contact contact = new Contact(LastName='Unit Contact',Email='unit@example.test',AccountId=account.Id);
            insert as system contact;
            insert as system new Case(Subject='Northstar unit power case',AccountId=account.Id,
                ContactId=contact.Id,Description='NS-100 power failure',Status='New',Origin='Web',Priority='Medium');
            insert as system new Support_Slot__c(Start__c=System.now().addDays(3),End__c=System.now().addDays(3).addHours(1),
                Capacity__c=1,Reserved__c=0,External_Key__c='NS-UNIT-SLOT');
            insert as system new Support_Guide__c(Product__c='NS-100',Issue_Tag__c='power',Content__c='Inspect the status LED. Do not open the enclosure.',Version__c='1.0',External_Key__c='NS-UNIT-GUIDE');
        }
    }
    private static User actor(String name) { return [SELECT Id FROM User WHERE LastName=:name LIMIT 1]; }
    private static Case selectedCase() { return [SELECT Id,Description,Status,Subject,Priority,AccountId,ContactId,OwnerId FROM Case WHERE Subject='Northstar unit power case' LIMIT 1]; }
    private static Support_Slot__c slot() { return [SELECT Id,Capacity__c,Reserved__c FROM Support_Slot__c WHERE External_Key__c='NS-UNIT-SLOT' LIMIT 1]; }
    @IsTest static void lookupAndEvidenceUseAccessibleRecords() {
        System.runAs(actor('NorthstarUnitOperator')) {
            Test.startTest();
            List<Case> results=SupportConsoleController.searchCases('Northstar unit');
            System.assertEquals(1,results.size());
            System.assertEquals('Northstar Unit Customer',results[0].Account.Name);
            System.assertEquals(1,SupportConsoleController.findGuides('power').size());
            Map<String,Object> context=SupportConsoleController.loadCase(results[0].Id);
            System.assertEquals(results[0].Id,((Case)context.get('selectedCase')).Id);
            Test.stopTest();
        }
    }
    @IsTest static void preparationFlowDoesNotWriteCaseAndConfirmationIsIdempotent() {
        System.runAs(actor('NorthstarUnitOperator')) {
            Case originalCase=selectedCase();
            Test.startTest();
            Pending_Operation__c operation=SupportConsoleController.prepare(originalCase.Id,'NOTE',null,'Operator-reviewed note');
            System.assertEquals('Pending',operation.State__c);
            System.assertEquals(originalCase.Description,[SELECT Description FROM Case WHERE Id=:originalCase.Id].Description);
            String first=SupportConsoleController.confirm(operation.Id);
            String afterFirst=[SELECT Description FROM Case WHERE Id=:originalCase.Id].Description;
            String second=SupportConsoleController.confirm(operation.Id);
            Test.stopTest();
            System.assertEquals(first,second);
            System.assertEquals(afterFirst,[SELECT Description FROM Case WHERE Id=:originalCase.Id].Description);
            System.assert(afterFirst.contains('Operator-reviewed note'));
            Case updatedCase=selectedCase();
            System.assertEquals(originalCase.AccountId,updatedCase.AccountId);System.assertEquals(originalCase.ContactId,updatedCase.ContactId);
            System.assertEquals(originalCase.Priority,updatedCase.Priority);System.assertEquals(originalCase.OwnerId,updatedCase.OwnerId);
            System.assertEquals(originalCase.Subject,updatedCase.Subject);System.assertEquals(originalCase.Status,updatedCase.Status);
        }
    }
    @IsTest static void bookingReservesExactlyOneSlotAndReplaysSafely() {
        System.runAs(actor('NorthstarUnitOperator')) {
            Id caseId=selectedCase().Id;Id slotId=slot().Id;
            Pending_Operation__c operation=SupportConsoleController.prepare(caseId,'BOOK',slotId,null);
            System.assertEquals(0,[SELECT COUNT() FROM Support_Appointment__c WHERE Case__c=:caseId]);
            String first=SupportConsoleController.confirm(operation.Id);
            System.assertEquals(first,SupportConsoleController.confirm(operation.Id));
            System.assertEquals(1,[SELECT COUNT() FROM Support_Appointment__c WHERE Case__c=:caseId]);
            System.assertEquals(1,[SELECT Reserved__c FROM Support_Slot__c WHERE Id=:slotId].Reserved__c);
        }
    }
    @IsTest static void fullSlotRejectsWithoutAppointment() {
        System.runAs(actor('NorthstarUnitOperator')) {
            Id caseId=selectedCase().Id;Id slotId=slot().Id;
            Pending_Operation__c operation=SupportConsoleController.prepare(caseId,'BOOK',slotId,null);
            update as user new Support_Slot__c(Id=slotId,Reserved__c=1);
            Boolean rejected=false;try { SupportConsoleController.confirm(operation.Id); } catch (Exception e) { rejected=true; }
            System.assert(rejected,'A filled slot must reject the stale booking.');
            System.assertEquals(0,[SELECT COUNT() FROM Support_Appointment__c WHERE Case__c=:caseId]);
            System.assertEquals('Pending',[SELECT State__c FROM Pending_Operation__c WHERE Id=:operation.Id].State__c);
        }
    }
    @IsTest static void secondBookingForCaseIsRejected() {
        System.runAs(actor('NorthstarUnitOperator')) {
            Id caseId=selectedCase().Id;Id slotId=slot().Id;
            SupportConsoleController.confirm(SupportConsoleController.prepare(caseId,'BOOK',slotId,null).Id);
            update as user new Support_Slot__c(Id=slotId,Capacity__c=2);
            Pending_Operation__c operation=SupportConsoleController.prepare(caseId,'BOOK',slotId,null);
            Boolean rejected=false;try {SupportConsoleController.confirm(operation.Id);} catch(Exception e){rejected=true;}
            System.assert(rejected);System.assertEquals(1,[SELECT COUNT() FROM Support_Appointment__c WHERE Case__c=:caseId]);
        }
    }
    @IsTest static void statusUpdateChangesOnlyAllowedField() {
        System.runAs(actor('NorthstarUnitOperator')) {
            Case originalCase=selectedCase();
            SupportConsoleController.confirm(SupportConsoleController.prepare(originalCase.Id,'STATUS',null,'Working').Id);
            Case updatedCase=selectedCase();System.assertEquals('Working',updatedCase.Status);
            System.assertEquals(originalCase.Description,updatedCase.Description);System.assertEquals(originalCase.Priority,updatedCase.Priority);
            System.assertEquals(originalCase.OwnerId,updatedCase.OwnerId);System.assertEquals(originalCase.AccountId,updatedCase.AccountId);
        }
    }
    @IsTest static void handoffCreatesTraceableOpenRequest() {
        System.runAs(actor('NorthstarUnitOperator')) {
            Id caseId=selectedCase().Id;
            Pending_Operation__c operation=SupportConsoleController.prepare(caseId,'HANDOFF',null,'Thermal issue requires human review');
            SupportConsoleController.confirm(operation.Id);SupportConsoleController.confirm(operation.Id);
            List<Handoff_Request__c> requests=[SELECT Status__c,Reason__c,Operation_Key__c FROM Handoff_Request__c WHERE Case__c=:caseId];
            System.assertEquals(1,requests.size());System.assertEquals('Open',requests[0].Status__c);
            System.assertEquals('Thermal issue requires human review',requests[0].Reason__c);
            System.assertEquals(String.valueOf(operation.Id),requests[0].Operation_Key__c);
        }
    }
    @IsTest static void canceledAndExpiredPreviewsCannotCommit() {
        System.runAs(actor('NorthstarUnitOperator')) {
            Id caseId=selectedCase().Id;
            Pending_Operation__c canceled=SupportConsoleController.prepare(caseId,'NOTE',null,'Must not persist');
            SupportConsoleController.reject(canceled.Id);
            Boolean rejected=false;try{SupportConsoleController.confirm(canceled.Id);}catch(Exception e){rejected=true;}
            System.assert(rejected);
            Pending_Operation__c expired=SupportConsoleController.prepare(caseId,'NOTE',null,'Must not persist');
            update as system new Pending_Operation__c(Id=expired.Id,Expires__c=System.now().addMinutes(-1));
            rejected=false;try{SupportConsoleController.confirm(expired.Id);}catch(Exception e){rejected=true;}
            System.assert(rejected);System.assertEquals('NS-100 power failure',selectedCase().Description);
        }
    }
    @IsTest static void changedCaseVersionRejectsPreview() {
        System.runAs(actor('NorthstarUnitOperator')) {
            Pending_Operation__c operation=SupportConsoleController.prepare(selectedCase().Id,'NOTE',null,'Stale note');
            update as system new Pending_Operation__c(Id=operation.Id,Case_Version__c=System.now().addDays(-1));
            Boolean rejected=false;try{SupportConsoleController.confirm(operation.Id);}catch(Exception e){rejected=true;}
            System.assert(rejected);System.assertEquals('NS-100 power failure',selectedCase().Description);
        }
    }
    @IsTest static void anotherOperatorCannotConfirmSomeoneElsesOperation() {
        Id operationId;
        System.runAs(actor('NorthstarUnitOperator')) {operationId=SupportConsoleController.prepare(selectedCase().Id,'NOTE',null,'Actor-bound note').Id;}
        System.runAs(actor('NorthstarUnitOther')) {
            Boolean rejected=false;try{SupportConsoleController.confirm(operationId);}catch(Exception e){rejected=true;}
            System.assert(rejected,'Even another permitted operator cannot confirm someone else’s preview.');
        }
        System.assertEquals('Pending',[SELECT State__c FROM Pending_Operation__c WHERE Id=:operationId].State__c);
    }
    @IsTest static void missingPermissionsDenyReadsAndPreparation() {
        Id caseId=selectedCase().Id;
        System.runAs(actor('NorthstarUnitDenied')) {
            Boolean readDenied=false;try{SupportContextService.requireCase(caseId);}catch(Exception e){readDenied=true;}
            System.assert(readDenied,'Minimum Access user must not read CRM case context.');
            Boolean writeDenied=false;try{SupportOperationService.prepare(caseId,'NOTE',null,'Forbidden');}catch(Exception e){writeDenied=true;}
            System.assert(writeDenied,'No custom operator permission means no preparation.');
        }
    }
    @IsTest static void operatorCannotForgeControlStateThroughUserModeDml() {
        System.runAs(actor('NorthstarUnitOperator')) {
            Pending_Operation__c operation=SupportConsoleController.prepare(selectedCase().Id,'NOTE',null,'Reviewed only');
            Boolean rejected=false;try{update as user new Pending_Operation__c(Id=operation.Id,State__c='Committed');}catch(Exception e){rejected=true;}
            System.assert(rejected);System.assertEquals('Pending',[SELECT State__c FROM Pending_Operation__c WHERE Id=:operation.Id].State__c);
        }
    }
    @IsTest static void invalidInputsAndInteractiveBatchAreRejected() {
        System.runAs(actor('NorthstarUnitOperator')) {
            Id caseId=selectedCase().Id;
            for (String kind : new List<String>{'DELETE','OWNER','PRIORITY'}) {
                Boolean rejected=false;try{SupportOperationService.prepare(caseId,kind,null,'Anything');}catch(Exception e){rejected=true;}
                System.assert(rejected);
            }
            Boolean rejected=false;try{SupportOperationService.prepare(caseId,'STATUS',null,'Escalated to arbitrary status');}catch(Exception e){rejected=true;}
            System.assert(rejected);
            List<SupportPrepareAction.Output> outputs=SupportPrepareAction.execute(new List<SupportPrepareAction.Input>{new SupportPrepareAction.Input(),new SupportPrepareAction.Input()});
            System.assertEquals(2,outputs.size());System.assertEquals(false,outputs[0].isSuccess);System.assertEquals(false,outputs[1].isSuccess);
            System.assertEquals(0,[SELECT COUNT() FROM Pending_Operation__c]);
        }
    }

    @IsTest static void agentReadActionsPreserveTypedOutcomesAndRejectBatches() {
        System.runAs(actor('NorthstarUnitOperator')) {
            SupportLookupAction.Input lookup=new SupportLookupAction.Input();lookup.searchTerm='Northstar unit';
            SupportLookupAction.Output customer=SupportLookupAction.execute(new List<SupportLookupAction.Input>{lookup})[0];
            System.assertEquals(true,customer.isSuccess);System.assert(customer.recordsJson.contains('Northstar unit power case'));
            System.assertEquals(false,SupportLookupAction.execute(new List<SupportLookupAction.Input>{lookup,lookup})[0].isSuccess);
            System.assertEquals(0,SupportLookupAction.execute(null).size());
            SupportKnowledgeAction.Input knowledge=new SupportKnowledgeAction.Input();knowledge.issue='power';
            SupportKnowledgeAction.Output evidence=SupportKnowledgeAction.execute(new List<SupportKnowledgeAction.Input>{knowledge})[0];
            System.assertEquals(true,evidence.isSuccess);System.assert(evidence.recordsJson.contains('Inspect the status LED'));
            System.assertEquals(false,SupportKnowledgeAction.execute(new List<SupportKnowledgeAction.Input>{knowledge,knowledge})[0].isSuccess);
            System.assertEquals(0,SupportKnowledgeAction.execute(null).size());
            SupportAvailabilityAction.Input availability=new SupportAvailabilityAction.Input();availability.caseId=selectedCase().Id;
            SupportAvailabilityAction.Output slots=SupportAvailabilityAction.execute(new List<SupportAvailabilityAction.Input>{availability})[0];
            System.assertEquals(true,slots.isSuccess);System.assert(slots.recordsJson.contains('Capacity__c'));
            System.assertEquals(false,SupportAvailabilityAction.execute(new List<SupportAvailabilityAction.Input>{availability,availability})[0].isSuccess);
            availability.caseId=null;
            System.assertEquals(false,SupportAvailabilityAction.execute(new List<SupportAvailabilityAction.Input>{availability})[0].isSuccess);
            System.assertEquals(0,SupportAvailabilityAction.execute(null).size());
        }
    }
    @IsTest static void deniedAgentReadActionsReturnFailureWithoutRecords() {
        System.runAs(actor('NorthstarUnitDenied')) {
            SupportLookupAction.Input lookup=new SupportLookupAction.Input();lookup.searchTerm='Northstar';
            SupportLookupAction.Output customer=SupportLookupAction.execute(new List<SupportLookupAction.Input>{lookup})[0];
            System.assertEquals(false,customer.isSuccess);System.assertEquals(null,customer.recordsJson);
            SupportKnowledgeAction.Input knowledge=new SupportKnowledgeAction.Input();knowledge.issue='power';
            SupportKnowledgeAction.Output evidence=SupportKnowledgeAction.execute(new List<SupportKnowledgeAction.Input>{knowledge})[0];
            System.assertEquals(false,evidence.isSuccess);System.assertEquals(null,evidence.recordsJson);
        }
    }
}
