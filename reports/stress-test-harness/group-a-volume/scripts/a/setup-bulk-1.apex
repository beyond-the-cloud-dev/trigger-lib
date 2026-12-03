Map<String, Object> r = new Map<String, Object>();
StressPlain.active = true;
Integer existing = [SELECT COUNT() FROM StressNode__c WHERE Status__c = 'BULK' AND Level__c >= 20 AND Level__c < 40];
r.put('existingBefore', existing);
if (existing == 0) {
    List<StressNode__c> rows = new List<StressNode__c>();
    for (Integer s = 20; s < 40; s++) {
        for (Integer i = 0; i < 200; i++) {
            rows.add(new StressNode__c(Name = 'B-' + String.valueOf(s).leftPad(2, '0') + '-' + String.valueOf(i).leftPad(3, '0'), Status__c = 'BULK', Level__c = s, Value__c = 0, Counter__c = 0));
        }
    }
    Map<String, Object> before = StressProbe.limitsNow();
    insert rows;
    r.put('delta', StressProbe.diff(before, StressProbe.limitsNow()));
    r.put('inserted', rows.size());
}
StressProbe.emit('setup-bulk-1', r);
