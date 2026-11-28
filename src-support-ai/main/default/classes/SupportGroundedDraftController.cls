/** Grounded drafting through the published Salesforce Prompt Builder template. */
public with sharing class SupportGroundedDraftController {
    @AuraEnabled
    public static Map<String,Object> generateDraft(Id caseId, Id guideId) {
        SupportContextService.requireCase(caseId);
        List<Support_Guide__c> guides = [SELECT Id, Name, Product__c, Issue_Tag__c, Content__c, Version__c
            FROM Support_Guide__c WHERE Id=:guideId WITH USER_MODE LIMIT 1];
        if (guides.isEmpty()) throw new AuraHandledException('Support reference unavailable.');
        ConnectApi.WrappedValue caseInput = new ConnectApi.WrappedValue();
        caseInput.value = new Map<String,String>{'id'=>String.valueOf(caseId)};
        ConnectApi.WrappedValue guideInput = new ConnectApi.WrappedValue();
        guideInput.value = new Map<String,String>{'id'=>String.valueOf(guideId)};
        ConnectApi.EinsteinPromptTemplateGenerationsInput input = new ConnectApi.EinsteinPromptTemplateGenerationsInput();
        input.inputParams = new Map<String,ConnectApi.WrappedValue>{'Input:supportCase'=>caseInput,'Input:guide'=>guideInput};
        input.isPreview = false;
        ConnectApi.EinsteinPromptTemplateGenerationsRepresentation result =
            ConnectApi.EinsteinLLM.generateMessagesForPromptTemplate('Support_Grounded_Response',input);
        if (result.generations == null || result.generations.isEmpty()) {
            throw new AuraHandledException('No draft returned. Check template activation and included generation limits.');
        }
        return new Map<String,Object>{'text'=>result.generations[0].text,'guideId'=>guides[0].Id,
            'guideName'=>guides[0].Name,'version'=>guides[0].Version__c,'product'=>guides[0].Product__c};
    }
}
