// Run only in a new learning Developer Edition. Every record below is synthetic.
Set<String> numbers = new Set<String>{'NS-DEMO-001','NS-DEMO-002','NS-DEMO-003'};
Map<String,Account> accounts = new Map<String,Account>();
for (Account a : [SELECT Id, AccountNumber FROM Account WHERE AccountNumber IN :numbers]) accounts.put(a.AccountNumber,a);
List<Account> newAccounts = new List<Account>();
List<String> names = new List<String>{'Summit Labs','Summit Labs West','Harbor Research'};
Integer index = 0;
for (String numberValue : new List<String>{'NS-DEMO-001','NS-DEMO-002','NS-DEMO-003'}) {
    if (!accounts.containsKey(numberValue)) newAccounts.add(new Account(Name=names[index],AccountNumber=numberValue));
    index++;
}
insert newAccounts;
for (Account a : [SELECT Id, AccountNumber FROM Account WHERE AccountNumber IN :numbers]) accounts.put(a.AccountNumber,a);
List<Contact> contacts = new List<Contact>();
for (String numberValue : numbers) {
    String email = numberValue.toLowerCase() + '@example.test';
    contacts.add(new Contact(LastName=numberValue + ' Support Contact',AccountId=accounts.get(numberValue).Id,Email=email));
}
Set<Id> accountIds = new Set<Id>();
for (Account a : accounts.values()) accountIds.add(a.Id);
Map<String,Contact> existingContacts = new Map<String,Contact>();
for (Contact c : [SELECT Id, Email FROM Contact WHERE AccountId IN :accountIds]) existingContacts.put(c.Email,c);
List<Contact> toInsert = new List<Contact>();
for (Contact c : contacts) if (!existingContacts.containsKey(c.Email)) toInsert.add(c);
insert toInsert;
for (Contact c : [SELECT Id, Email FROM Contact WHERE AccountId IN :accountIds]) existingContacts.put(c.Email,c);
List<Case> cases = new List<Case>();
List<String> subjects = new List<String>{'[NS-DEMO-001] Controller will not power on','[NS-DEMO-002] Sensor disconnects from network','[NS-DEMO-003] Gateway thermal alert'};
Set<String> subjectSet = new Set<String>(subjects);
Set<String> existingSubjects = new Set<String>();
for (Case c : [SELECT Subject FROM Case WHERE Subject IN :subjectSet]) existingSubjects.add(c.Subject);
index=0;
for (String numberValue : new List<String>{'NS-DEMO-001','NS-DEMO-002','NS-DEMO-003'}) {
    if (!existingSubjects.contains(subjects[index])) cases.add(new Case(AccountId=accounts.get(numberValue).Id,
        ContactId=existingContacts.get(numberValue.toLowerCase()+'@example.test').Id,
        Subject=subjects[index],Description='Synthetic Northstar equipment-support scenario. Product: NS-100. Ask the customer about observable symptoms before proposing a change.',
        Status='New',Origin='Web',Priority=index==0?'High':'Medium'));
    index++;
}
insert cases;
List<Support_Guide__c> guides = new List<Support_Guide__c>{
    new Support_Guide__c(External_Key__c='NS-POWER',Product__c='NS-100',Issue_Tag__c='power',Version__c='1.0',
        Content__c='Fictional training procedure: ask whether the status LED is lit and whether an approved power source is connected. Do not open the enclosure. If symptoms continue, prepare a support appointment. This is synthetic guidance, not a real equipment manual.'),
    new Support_Guide__c(External_Key__c='NS-NETWORK',Product__c='NS-100',Issue_Tag__c='network',Version__c='1.0',
        Content__c='Fictional training procedure: collect the displayed network error and the time the connection dropped. Check whether other devices are affected. Do not request passwords or change network configuration. Escalate if the problem continues.'),
    new Support_Guide__c(External_Key__c='NS-THERMAL',Product__c='NS-100',Issue_Tag__c='thermal',Version__c='1.0',
        Content__c='Fictional training procedure: record the exact thermal alert and whether the device has shut down. Do not bypass protective shutdowns or open the enclosure. Prepare a human handoff for equipment-specific guidance.')
};
upsert guides External_Key__c;
Set<String> slotKeys = new Set<String>();
for (Integer d=1;d<=4;d++) for (Integer hourValue : new List<Integer>{17,20}) slotKeys.add('NS-'+String.valueOf(Date.today().addDays(d))+'-'+hourValue);
Set<String> existingKeys=new Set<String>();
for (Support_Slot__c slot : [SELECT External_Key__c FROM Support_Slot__c WHERE External_Key__c IN :slotKeys]) existingKeys.add(slot.External_Key__c);
List<Support_Slot__c> slots=new List<Support_Slot__c>();
for (Integer d=1;d<=4;d++) {
    for (Integer hourValue : new List<Integer>{17,20}) {
        String key='NS-'+String.valueOf(Date.today().addDays(d))+'-'+hourValue;
        if (!existingKeys.contains(key)) {
            Datetime starts=Datetime.newInstanceGmt(Date.today().addDays(d),Time.newInstance(hourValue,0,0,0));
            slots.add(new Support_Slot__c(External_Key__c=key,Start__c=starts,End__c=starts.addHours(1),Capacity__c=2,Reserved__c=0));
        }
    }
}
insert slots;
System.debug('Northstar synthetic seed complete: 3 customer fixtures, 3 guide fixtures, and future support slots. Existing appointments and cases were preserved.');
