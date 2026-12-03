Map<String, Object> r = new Map<String, Object>();
r.put('popName', String.valueOf(new StressPops.P001()));
r.put('wrName', String.valueOf(new StressWrites.W001()));
Savepoint sp = Database.setSavepoint();
try {
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, StressRegistry.family('StressPops', 'P', 3));
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, StressRegistry.family('StressWrites', 'W', 2));
    StressConfig.writerMode = 'UPDATE_PARENT';
    StressNode__c root = new StressNode__c(Name = 'root');
    insert root;
    List<StressNode__c> kids = new List<StressNode__c>();
    for (Integer i = 0; i < 5; i++) {
        kids.add(new StressNode__c(Name = 'kid' + i, Parent__c = root.Id));
    }
    Map<String, Object> before = StressProbe.limitsNow();
    insert kids;
    r.put('delta', StressProbe.diff(before, StressProbe.limitsNow()));
    r.put('root', [SELECT Note__c, Counter__c FROM StressNode__c WHERE Id = :root.Id]);
    r.put('kids', [SELECT Counter__c FROM StressNode__c WHERE Parent__c = :root.Id LIMIT 2]);
} catch (Exception e) {
    r.put('exception', e.getTypeName() + ': ' + e.getMessage());
}
Database.rollback(sp);
StressProbe.emit('smoke', r);
