/** Pronto-style typed invocable adapter over the equipment-support service layer. */
public with sharing class SupportKnowledgeAction {
    @InvocableMethod(label='Get Support References' description='Retrieve accessible CRM support guides by product or issue tag. Return source IDs and versions. This is not Data 360 search.')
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
                response.recordsJson = JSON.serialize(SupportContextService.guides(request.issue));
                response.isSuccess=true; response.message='Completed action. Inspect recordsJson for the actual state.';
            } catch (Exception error) { response.isSuccess=false; response.message=error.getMessage(); }
            outputs.add(response);
        }
        return outputs;
    }
    public class Input {
        @InvocableVariable(label='issue') public String issue;
    }
    public class Output {
        @InvocableVariable public Boolean isSuccess;
        @InvocableVariable public String message;
        @InvocableVariable public String recordsJson;
    }
}
