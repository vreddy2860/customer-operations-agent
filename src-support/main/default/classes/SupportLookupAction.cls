/** Pronto-style typed invocable adapter over the equipment-support service layer. */
public with sharing class SupportLookupAction {
    @InvocableMethod(label='Look Up Support Cases' description='Search accessible cases; return all candidates and clarify ambiguous customers.')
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
                response.recordsJson = JSON.serialize(SupportContextService.searchCases(request.searchTerm));
                response.isSuccess=true; response.message='Completed action. Inspect recordsJson for the actual state.';
            } catch (Exception error) { response.isSuccess=false; response.message=error.getMessage(); }
            outputs.add(response);
        }
        return outputs;
    }
    public class Input {
        @InvocableVariable(label='searchTerm') public String searchTerm;
    }
    public class Output {
        @InvocableVariable public Boolean isSuccess;
        @InvocableVariable public String message;
        @InvocableVariable public String recordsJson;
    }
}
