Map<String, Object> r = new Map<String, Object>();
StressPlain.active = true;
Integer existing = [SELECT COUNT() FROM StressNode__c WHERE Status__c IN ('A3ONE', 'A3MANY')];
r.put('existingBefore', existing);
if (existing == 0) {
    List<StressNode__c> rows = new List<StressNode__c>{ new StressNode__c(Name = 'A3-ONE', Status__c = 'A3ONE') };
    for (Integer i = 0; i < 200; i++) {
        rows.add(new StressNode__c(Name = 'A3-P' + String.valueOf(i).leftPad(3, '0'), Status__c = 'A3MANY'));
    }
    insert rows;
    r.put('inserted', rows.size());
}
StressProbe.emit('a3-setup', r);
