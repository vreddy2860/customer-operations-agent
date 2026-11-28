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
        return SupportOperationService.prepare(caseId,kind,slotId,value);
    }
    @AuraEnabled
    public static String confirm(Id operationId) { return SupportOperationService.confirm(operationId); }
    @AuraEnabled
    public static void reject(Id operationId) { SupportOperationService.reject(operationId); }
}
