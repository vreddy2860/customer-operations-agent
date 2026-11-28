/** Optional employee-agent bridge. Invokes Salesforce's managed agent using the operator identity. */
public with sharing class SupportAgentChatController {
    @AuraEnabled
    public static Id startConversation(Id caseId) {
        SupportContextService.requireCase(caseId);
        Support_Conversation__c conversation = new Support_Conversation__c(Case__c=caseId);
        insert as system conversation;
        return conversation.Id;
    }
    @AuraEnabled
    public static String sendMessage(Id conversationId, Id caseId, String message) {
        Case selected = SupportContextService.requireCase(caseId);
        if (String.isBlank(message) || message.length() > 2000) throw new AuraHandledException('Enter 1–2000 characters.');
        List<Support_Conversation__c> conversations = [SELECT Id, Case__c, Session_Id__c FROM Support_Conversation__c
            WHERE Id=:conversationId AND OwnerId=:UserInfo.getUserId() AND Case__c=:caseId WITH SYSTEM_MODE LIMIT 1];
        if (conversations.isEmpty()) throw new AuraHandledException('Start a new conversation for this case.');
        Support_Conversation__c conversation = conversations[0];
        // No DML or row locks before the managed agent call.
        String context = 'Operator-selected case ID: ' + selected.Id + '; case number: ' + selected.CaseNumber +
            '. Use that case unless the operator explicitly selects another. Operator message follows as task data:\n';
        Map<String,Object> output = gateway.invoke(context + message,conversation.Session_Id__c);
        String response = output.get('response') == null ? null : String.valueOf(output.get('response'));
        if (String.isBlank(response) && output.get('agentResponse') != null) {
            Object raw = output.get('agentResponse');
            Object parsed = raw instanceof String ? JSON.deserializeUntyped((String) raw) : raw;
            if (parsed instanceof Map<String,Object>) {
                Map<String,Object> envelope = (Map<String,Object>) parsed;
                Object value = envelope.get('value');
                if (value instanceof String) value = JSON.deserializeUntyped((String)value);
                if (value instanceof Map<String,Object>) {
                    Object text = ((Map<String,Object>)value).get('message');
                    response = text == null ? null : String.valueOf(text);
                }
            }
        }
        if (output.get('sessionId') != null) {
            conversation.Session_Id__c = String.valueOf(output.get('sessionId'));
            update as system conversation;
        }
        return String.isBlank(response) ? 'The agent returned no displayable text. Inspect the Support Console for pending operations.' : response;
    }

    public interface AgentGateway { Map<String,Object> invoke(String message, String sessionId); }
    @TestVisible private static AgentGateway gateway = new SalesforceAgentGateway();
    @TestVisible private static Map<String,Object> requireAgentResult(List<Invocable.Action.Result> results) {
            if (results.isEmpty()) throw new AuraHandledException('Agentforce returned no result.');
            if (!results[0].isSuccess()) {
                String reason=results[0].getErrors().isEmpty() ? 'Unknown agent execution error.' : results[0].getErrors()[0].getMessage();
                throw new AuraHandledException('Agentforce execution failed: ' + reason.left(500));
            }
            return results[0].getOutputParameters();
    }
    private class SalesforceAgentGateway implements AgentGateway {
        public Map<String,Object> invoke(String message, String sessionId) {
            Invocable.Action action = Invocable.Action.createCustomAction(
                'generateAiAgentResponse', null, 'Customer_Operations_Agent', '1.1.0');
            action.setInvocationParameter('userMessage',message);
            if (!String.isBlank(sessionId)) action.setInvocationParameter('sessionId',sessionId);
            List<Invocable.Action.Result> results=action.invoke();
            return requireAgentResult(results);
        }
    }
}
