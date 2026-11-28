/** Equipment-support service layer, following Salesforce Pronto's service/action separation. */
public with sharing class SupportContextService {
    public static Case requireCase(Id caseId) {
        if (caseId == null || caseId.getSObjectType() != Case.SObjectType) {
            throw new AuraHandledException('Select a case first.');
        }
        List<Case> records = [SELECT Id, CaseNumber, Subject, Description, Status, Priority,
            AccountId, Account.Name, ContactId, Contact.Name, LastModifiedDate
            FROM Case WHERE Id = :caseId WITH USER_MODE LIMIT 1];
        if (records.isEmpty()) throw new AuraHandledException('Case unavailable or access denied.');
        return records[0];
    }
    public static List<Case> searchCases(String searchTerm) {
        String pattern = '%' + (String.isBlank(searchTerm) ? '' : searchTerm.trim().left(80)) + '%';
        return [SELECT Id, CaseNumber, Subject, Status, Priority, Account.Name, Contact.Name
            FROM Case WHERE Subject LIKE :pattern OR CaseNumber LIKE :pattern OR Account.Name LIKE :pattern
            WITH USER_MODE ORDER BY CreatedDate DESC LIMIT 25];
    }
    public static List<Support_Slot__c> slots() {
        Datetime nowValue = System.now();
        List<Support_Slot__c> available = new List<Support_Slot__c>();
        for (Support_Slot__c slot : [SELECT Id, Name, Start__c, End__c, Capacity__c, Reserved__c
            FROM Support_Slot__c WHERE Start__c > :nowValue WITH USER_MODE ORDER BY Start__c LIMIT 50]) {
            if (slot.Capacity__c > slot.Reserved__c) available.add(slot);
        }
        return available;
    }
    public static List<Support_Guide__c> guides(String issue) {
        // Deterministic CRM fallback. Data 360 semantic retrieval is a separate setup stage.
        String pattern = '%' + (String.isBlank(issue) ? '' : issue.trim().left(80)) + '%';
        return [SELECT Id, Name, Product__c, Issue_Tag__c, Content__c, Version__c
            FROM Support_Guide__c WHERE Issue_Tag__c LIKE :pattern OR Product__c LIKE :pattern
            WITH USER_MODE LIMIT 8];
    }
}
