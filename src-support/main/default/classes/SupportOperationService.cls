/**
 * Prepares changes for an operator. Confirmation is deliberately NOT an invocable agent action.
 * Pending_Operation__c is service-owned control state; business DML uses explicit user mode.
 */
public with sharing class SupportOperationService {
    // Domain failures must be catchable from Flow and Agentforce as well as LWC.
    public class SupportOperationException extends Exception {}
    public static Pending_Operation__c prepare(Id caseId, String kind, Id slotId, String value) {
        requireOperator();
        Case selected = SupportContextService.requireCase(caseId);
        if (kind != 'BOOK' && kind != 'NOTE' && kind != 'STATUS' && kind != 'HANDOFF') {
            throw new SupportOperationException('Unsupported operation.');
        }
        String preview;
        if (kind == 'BOOK') {
            List<Support_Slot__c> slots = [SELECT Id, Start__c, End__c, Capacity__c, Reserved__c
                FROM Support_Slot__c WHERE Id = :slotId WITH USER_MODE LIMIT 1];
            if (slots.isEmpty() || slots[0].Start__c <= System.now() || slots[0].Reserved__c >= slots[0].Capacity__c) {
                throw new SupportOperationException('Slot unavailable. Refresh availability.');
            }
            preview = 'Book case ' + selected.CaseNumber + ' for ' + slots[0].Start__c.formatGmt('yyyy-MM-dd HH:mm') + ' UTC.';
        } else {
            if (String.isBlank(value) || value.length() > 2000) throw new SupportOperationException('Enter 1–2000 characters.');
            if (kind == 'STATUS') requireStatus(value);
            preview = kind + ' on case ' + selected.CaseNumber + ': ' + value;
        }
        Pending_Operation__c operation = new Pending_Operation__c(Case__c=caseId,
            Kind__c=kind, Slot__c=(kind == 'BOOK' ? slotId : null), Payload__c=value,
            Preview__c=preview, Case_Version__c=selected.LastModifiedDate,
            Expires__c=System.now().addMinutes(15), State__c='Pending');
        // Explicit system access is restricted to control records, owned by the current operator.
        insert as system operation;
        return operation;
    }
    @AuraEnabled
    public static String confirm(Id operationId) {
        requireOperator();
        List<Pending_Operation__c> records = [SELECT Id, OwnerId, Case__c, Slot__c, Kind__c,
            Payload__c, Case_Version__c, Expires__c, State__c, Result__c
            FROM Pending_Operation__c WHERE Id = :operationId AND OwnerId = :UserInfo.getUserId() WITH SYSTEM_MODE FOR UPDATE];
        if (records.isEmpty()) throw new SupportOperationException('Operation unavailable.');
        Pending_Operation__c operation = records[0];
        // Reauthorize current case access even on retries.
        SupportContextService.requireCase(operation.Case__c);
        if (operation.State__c == 'Committed') return operation.Result__c;
        if (operation.State__c != 'Pending' || operation.Expires__c <= System.now()) {
            throw new SupportOperationException('Preview expired or canceled. Prepare a new operation.');
        }
        List<Case> cases = [SELECT Id, Description, Status, IsClosed, LastModifiedDate FROM Case
            WHERE Id = :operation.Case__c WITH USER_MODE FOR UPDATE];
        Case selected = cases[0];
        if (selected.LastModifiedDate != operation.Case_Version__c) {
            throw new SupportOperationException('Case changed after this preview. Refresh and prepare again.');
        }
        String result;
        if (operation.Kind__c == 'BOOK') {
            if (selected.IsClosed) throw new SupportOperationException('Reopen the case before booking support.');
            List<Support_Slot__c> slots = [SELECT Id, Start__c, Capacity__c, Reserved__c FROM Support_Slot__c
                WHERE Id = :operation.Slot__c WITH USER_MODE FOR UPDATE];
            if (slots.isEmpty() || slots[0].Start__c <= System.now() || slots[0].Reserved__c >= slots[0].Capacity__c) {
                throw new SupportOperationException('Slot filled or expired. Select another slot.');
            }
            // Locking the case serializes different requests for the same case.
            List<Support_Appointment__c> existing = [SELECT Id FROM Support_Appointment__c
                WHERE Case__c = :selected.Id AND Status__c = 'Scheduled' WITH USER_MODE LIMIT 1];
            if (!existing.isEmpty()) throw new SupportOperationException('This case already has a scheduled appointment.');
            Support_Appointment__c appointment = new Support_Appointment__c(Case__c=selected.Id,
                Slot__c=slots[0].Id, Status__c='Scheduled', Operation_Key__c=String.valueOf(operation.Id));
            insert as user appointment;
            update as user new Support_Slot__c(Id=slots[0].Id, Reserved__c=slots[0].Reserved__c + 1);
            result = 'Appointment created: ' + appointment.Id;
        } else if (operation.Kind__c == 'NOTE') {
            String description = (selected.Description == null ? '' : selected.Description) + '\n\nSupport note: ' + operation.Payload__c;
            if (description.length() > 32000) throw new SupportOperationException('Case description is full. Use a handoff.');
            update as user new Case(Id=selected.Id, Description=description);
            result = 'Support note added.';
        } else if (operation.Kind__c == 'STATUS') {
            requireStatus(operation.Payload__c);
            update as user new Case(Id=selected.Id, Status=operation.Payload__c);
            result = 'Case status updated to ' + operation.Payload__c + '.';
        } else if (operation.Kind__c == 'HANDOFF') {
            Handoff_Request__c handoff = new Handoff_Request__c(Case__c=selected.Id,
                Reason__c=operation.Payload__c, Status__c='Open', Operation_Key__c=String.valueOf(operation.Id));
            insert as user handoff;
            result = 'Handoff request created: ' + handoff.Id + '. Awaiting human review.';
        } else throw new SupportOperationException('Unsupported operation.');
        operation.State__c = 'Committed';
        operation.Result__c = result;
        update as system operation;
        return result;
    }
    public static void reject(Id operationId) {
        requireOperator();
        List<Pending_Operation__c> operations = [SELECT Id, State__c FROM Pending_Operation__c
            WHERE Id=:operationId AND OwnerId=:UserInfo.getUserId() WITH SYSTEM_MODE FOR UPDATE];
        if (!operations.isEmpty() && operations[0].State__c == 'Pending') {
            operations[0].State__c='Canceled';
            update as system operations;
        }
    }
    private static void requireOperator() {
        if (!FeatureManagement.checkPermission('Confirm_Support_Operations')) {
            throw new SupportOperationException('Support operator permission required.');
        }
    }
    private static void requireStatus(String value) {
        Set<String> allowedStatuses = new Set<String>{'New','Working','Closed'};
        if (!allowedStatuses.contains(value)) {
            throw new SupportOperationException('Choose New, Working, or Closed.');
        }
    }
}
