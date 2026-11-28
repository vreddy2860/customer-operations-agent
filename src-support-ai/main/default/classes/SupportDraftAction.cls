public with sharing class SupportDraftAction {
    @InvocableMethod(label='SupportDraftAction' description='Generate a grounded draft using the selected accessible case and source guide through Prompt Builder. This does not write CRM records.')
    public static List<Output> execute(List<Input> requests) {
        List<Output> outputs = new List<Output>();
        if (requests == null) return outputs;
        for (Input request : requests) {
            Output response = new Output();
            if (requests.size() != 1) { response.isSuccess=false; response.message='Use one interactive request at a time.'; }
            else {
                try { response.recordsJson=JSON.serialize(SupportGroundedDraftController.generateDraft(request.caseId,request.guideId)); response.isSuccess=true; response.message='Inspect the returned state and source evidence.'; }
                catch (Exception error) { response.isSuccess=false; response.message=error.getMessage(); }
            }
            outputs.add(response);
        }
        return outputs;
    }
    public class Input {
        @InvocableVariable(required=true) public Id caseId;
        @InvocableVariable(required=true) public Id guideId;
    }
    public class Output {
        @InvocableVariable public Boolean isSuccess;
        @InvocableVariable public String message;
        @InvocableVariable public String recordsJson;
    }
}
