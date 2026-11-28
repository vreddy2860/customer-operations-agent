/** Reads only the external profile linked to an already-authorized case. Never writes CRM. */
public with sharing class SupportData360Controller {
    @AuraEnabled
    public static Map<String,Object> loadProfile(Id caseId) {
        SupportContextService.requireCase(caseId);
        Map<String,Object> result = new Map<String,Object>{'state'=>'SETUP_REQUIRED',
            'message'=>'Customer enrichment is not connected yet. Current case information remains available.'};
        Support_Data360_Config__mdt config = configOverride != null ? configOverride : Support_Data360_Config__mdt.getInstance('Default');
        if (config == null || config.Enabled__c != true) return result;
        List<Case> cases = [SELECT Account.AccountNumber, Contact.Email FROM Case WHERE Id=:caseId WITH USER_MODE LIMIT 1];
        if (cases.isEmpty() || cases[0].Account == null || cases[0].Contact == null ||
            String.isBlank(cases[0].Account.AccountNumber) || String.isBlank(cases[0].Contact.Email)) {
            result.put('state','MISSING_LINK'); result.put('message','The selected case needs an account number and contact email for an exact profile match.');
            return result;
        }
        try {
            String rawObjectName = config.Profile_Object__c;
            String objectName = identifier(rawObjectName);
            if (!rawObjectName.endsWith('__dll') && !rawObjectName.endsWith('__dlm')) throw new ProfileException('Invalid profile object.');
            String accountNumber = literal(cases[0].Account.AccountNumber);
            String contactEmail = literal(cases[0].Contact.Email.trim().toLowerCase());
            ConnectApi.CdpQueryInput input = new ConnectApi.CdpQueryInput();
            input.sql = 'SELECT ' + identifier(config.Profile_Id_Field__c) + ' AS profile_id, ' +
                identifier(config.Tier_Field__c) + ' AS support_tier, ' + identifier(config.Product_Field__c) +
                ' AS product, ' + identifier(config.Updated_Field__c) + ' AS updated_at FROM ' + objectName +
                ' WHERE ' + identifier(config.Account_Field__c) + ' = ' + accountNumber +
                ' AND LOWER(' + identifier(config.Email_Field__c) + ') = ' + contactEmail + ' LIMIT 2';
            Map<String,Object> payload = gateway.query(input.sql);
            List<Object> rows = (List<Object>)payload.get('data');
            if (rows == null || rows.isEmpty()) {
                result.put('state','NOT_FOUND'); result.put('message','No ingested external profile matches this case’s exact account and contact.');
            } else if (rows.size() != 1) {
                result.put('state','AMBIGUOUS'); result.put('message','Multiple source profiles matched. Resolve the source identity before using enrichment.');
            } else {
                Object row = rows[0];
                List<Object> values;
                if (row instanceof List<Object>) values = (List<Object>)row;
                else if (row instanceof Map<String,Object>) values = (List<Object>)((Map<String,Object>)row).get('rowData');
                if (values == null || values.size() < 4) throw new ProfileException('Unsupported profile response.');
                Map<String,Object> metadata = (Map<String,Object>)payload.get('metadata');
                result.put('profileId',column(values,metadata,'profile_id'));
                result.put('tier',column(values,metadata,'support_tier'));
                result.put('product',column(values,metadata,'product'));
                result.put('updatedAt',column(values,metadata,'updated_at'));
                result.put('sourceObject',rawObjectName);
                result.put('state','CONNECTED'); result.put('message','External profile retrieved from Data 360 using the selected case’s account and contact.');
            }
        } catch (Exception error) {
            // Keep backend/query details out of the operator UI; no sample profile is substituted.
            result.put('state','UNAVAILABLE'); result.put('message','Data 360 enrichment is currently unavailable. Check provisioning, access, and the configured source.');
        }
        return result;
    }
    private static Object column(List<Object> row, Map<String,Object> metadata, String name) {
        if (metadata == null || !metadata.containsKey(name)) throw new ProfileException('Missing profile column.');
        Map<String,Object> entry = (Map<String,Object>)metadata.get(name);
        Integer position = Integer.valueOf(String.valueOf(entry.get('placeInOrder')));
        return row[position];
    }
    private static String identifier(String value) {
        if (String.isBlank(value) || !Pattern.matches('[A-Za-z][A-Za-z0-9_]*',value)) throw new ProfileException('Invalid configured identifier.');
        return '"' + value + '"';
    }
    private static String literal(String value) { return '\'' + value.replace('\'','\'\'') + '\''; }
    private class ProfileException extends Exception {}

    public interface QueryGateway { Map<String,Object> query(String sql); }
    @TestVisible private static QueryGateway gateway = new SalesforceQueryGateway();
    @TestVisible private static Support_Data360_Config__mdt configOverride;
    private class SalesforceQueryGateway implements QueryGateway {
        public Map<String,Object> query(String sql) {
            ConnectApi.CdpQueryInput input = new ConnectApi.CdpQueryInput(); input.sql=sql;
            return (Map<String,Object>)JSON.deserializeUntyped(JSON.serialize(ConnectApi.CdpQuery.queryAnsiSqlV2(input)));
        }
    }
}
