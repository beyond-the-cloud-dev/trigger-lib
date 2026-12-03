Map<String, Object> r = new Map<String, Object>();
Integer n = 2000;
Integer t0 = Limits.getCpuTime();
for (Integer i = 0; i < n; i++) {
    Map<String, SObjectField> m = StressNode__c.SObjectType.getDescribe().fields.getMap();
}
r.put('StressNode__c fields.getMap() x2000 ms', Limits.getCpuTime() - t0);
r.put('StressNode__c field count', StressNode__c.SObjectType.getDescribe().fields.getMap().size());
t0 = Limits.getCpuTime();
for (Integer i = 0; i < 500; i++) {
    Map<String, SObjectField> m = Account.SObjectType.getDescribe().fields.getMap();
}
r.put('Account fields.getMap() x500 ms', Limits.getCpuTime() - t0);
r.put('Account field count', Account.SObjectType.getDescribe().fields.getMap().size());
Id fakeId = StressNode__c.SObjectType.getDescribe().getKeyPrefix() + '000000000001';
DML.Committable sameId = new DML().combineOnDuplicate().systemMode().withoutSharing();
t0 = Limits.getCpuTime();
for (Integer i = 0; i < n; i++) {
    sameId.toUpdate(new StressNode__c(Id = fakeId, Note__c = 'n' + i));
}
r.put('toUpdate same Id x2000 (1999 merges) ms', Limits.getCpuTime() - t0);
DML.Committable distinctIds = new DML().combineOnDuplicate().systemMode().withoutSharing();
List<Id> ids = new List<Id>();
String prefix = StressNode__c.SObjectType.getDescribe().getKeyPrefix();
for (Integer i = 0; i < n; i++) {
    ids.add(Id.valueOf(prefix + String.valueOf(100000 + i).leftPad(12, '0')));
}
t0 = Limits.getCpuTime();
for (Integer i = 0; i < n; i++) {
    distinctIds.toUpdate(new StressNode__c(Id = ids[i], Note__c = 'n' + i));
}
r.put('toUpdate distinct Ids x2000 (0 merges) ms', Limits.getCpuTime() - t0);
Id fakeAccountId = Account.SObjectType.getDescribe().getKeyPrefix() + '000000000001';
DML.Committable sameAccount = new DML().combineOnDuplicate().systemMode().withoutSharing();
t0 = Limits.getCpuTime();
for (Integer i = 0; i < 500; i++) {
    sameAccount.toUpdate(new Account(Id = fakeAccountId, Description = 'n' + i));
}
r.put('Account toUpdate same Id x500 (499 merges) ms', Limits.getCpuTime() - t0);
StressProbe.emit('c8-merge-cost', r);
