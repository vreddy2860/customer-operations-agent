public with sharing class SupportData360Action {
    @InvocableMethod(label='SupportData360Action' description='Retrieve the actual Data 360 external support profile for an accessible case. Never invent missing enrichment.')
    public static List<Output> execute(List<Input> requests) {
        List<Output> outputs = new List<Output>();
        if (requests == null) return outputs;
        for (Input request : requests) {
            Output response = new Output();
            if (requests.size() != 1) { response.isSuccess=false; response.message='Use one interactive request at a time.'; }
            else {
                try { response.recordsJson=JSON.serialize(SupportData360Controller.loadProfile(request.caseId)); response.isSuccess=true; response.message='Inspect the returned state and source evidence.'; }
                catch (Exception error) { response.isSuccess=false; response.message=error.getMessage(); }
            }
            outputs.add(response);
        }
        return outputs;
    }
    public class Input {
        @InvocableVariable(required=true) public Id caseId;
    }
    public class Output {
        @InvocableVariable public Boolean isSuccess;
        @InvocableVariable public String message;
        @InvocableVariable public String recordsJson;
    }
}
