public with sharing class SupportConsoleController {
    @AuraEnabled(cacheable=true)
    public static List<Case> searchCases(String searchTerm) { return SupportContextService.searchCases(searchTerm); }
    @AuraEnabled
    public static Map<String,Object> loadCase(Id caseId) {
        Case selected = SupportContextService.requireCase(caseId);
        return new Map<String,Object>{'selectedCase'=>selected, 'slots'=>SupportContextService.slots(),
            'appointments'=>[SELECT Id, Name, Status__c, Slot__r.Start__c FROM Support_Appointment__c
                WHERE Case__c=:caseId WITH USER_MODE ORDER BY CreatedDate DESC LIMIT 10],
            'handoffs'=>[SELECT Id, Name, Status__c, Reason__c FROM Handoff_Request__c
                WHERE Case__c=:caseId WITH USER_MODE ORDER BY CreatedDate DESC LIMIT 10],
            'pending'=>[SELECT Id, Preview__c, State__c, Expires__c FROM Pending_Operation__c
                WHERE Case__c=:caseId AND OwnerId=:UserInfo.getUserId() AND State__c='Pending'
                WITH USER_MODE ORDER BY CreatedDate DESC LIMIT 10]};
    }
    @AuraEnabled(cacheable=true)
    public static List<Support_Guide__c> findGuides(String issue) { return SupportContextService.guides(issue); }
    @AuraEnabled
    public static Pending_Operation__c prepare(Id caseId, String kind, Id slotId, String value) {
        // Both the console and the agent use the deployed Flow orchestration.
        // Flow calls the typed Apex adapter; the service owns mutation invariants.
        Flow.Interview interview = Flow.Interview.createInterview('Prepare_Support_Operation',
            new Map<String,Object>{'caseId'=>String.valueOf(caseId), 'kind'=>kind,
                'slotId'=>slotId == null ? null : String.valueOf(slotId), 'value'=>value});
        interview.start();
        if ((Boolean) interview.getVariableValue('isSuccess') != true) {
            throw new AuraHandledException(String.valueOf(interview.getVariableValue('message')));
        }
        return (Pending_Operation__c) JSON.deserialize(
            String.valueOf(interview.getVariableValue('recordsJson')), Pending_Operation__c.class);
    }
    @AuraEnabled
    public static String confirm(Id operationId) {
        try { return SupportOperationService.confirm(operationId); }
        catch (SupportOperationService.SupportOperationException error) {
            throw new AuraHandledException(error.getMessage());
        }
    }
    @AuraEnabled
    public static void reject(Id operationId) { SupportOperationService.reject(operationId); }
}
