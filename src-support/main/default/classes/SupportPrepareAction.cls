/** Pronto-style typed invocable adapter over the equipment-support service layer. */
public with sharing class SupportPrepareAction {
    @InvocableMethod(label='Prepare Support Operation' description='Prepare BOOK, NOTE, STATUS, or HANDOFF. Never commits. Operator must confirm the exact preview in the support console.')
    public static List<Output> execute(List<Input> requests) {
        List<Output> outputs = new List<Output>();
        if (requests == null) return outputs;
        if (requests.size() > 1) {
            for (Input ignored : requests) {
                Output response = new Output(); response.isSuccess=false;
                response.message='This interactive action accepts one request at a time.'; outputs.add(response);
            }
            return outputs;
        }
        for (Input request : requests) {
            Output response = new Output();
            try {
                Pending_Operation__c operation = SupportOperationService.prepare(request.caseId, request.kind, request.slotId, request.value); response.recordsJson = JSON.serialize(operation);
                response.isSuccess=true; response.message='Completed action. Inspect recordsJson for the actual state.';
            } catch (Exception error) { response.isSuccess=false; response.message=error.getMessage(); }
            outputs.add(response);
        }
        return outputs;
    }
    public class Input {
        @InvocableVariable(label='caseId') public Id caseId;
        @InvocableVariable(label='kind') public String kind;
        @InvocableVariable(label='slotId') public Id slotId;
        @InvocableVariable(label='value') public String value;
    }
    public class Output {
        @InvocableVariable public Boolean isSuccess;
        @InvocableVariable public String message;
        @InvocableVariable public String recordsJson;
    }
}
