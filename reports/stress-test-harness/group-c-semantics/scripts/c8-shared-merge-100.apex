Map<String, Object> r = new Map<String, Object>();
Savepoint sp = Database.setSavepoint();
try {
    StressConfig.writerMode = 'UPDATE_PARENT';
    StressNode__c parent = new StressNode__c(Name = 'parent');
    insert parent;
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, StressRegistry.family('StressWrites', 'W', 100));
    List<StressNode__c> rows = new List<StressNode__c>();
    for (Integer i = 0; i < 200; i++) {
        rows.add(new StressNode__c(Name = 'c' + i, Parent__c = parent.Id));
    }
    StressProbe.note('before insert cpu=' + Limits.getCpuTime());
    Map<String, Object> before = StressProbe.limitsNow();
    insert rows;
    r.put('delta', StressProbe.diff(before, StressProbe.limitsNow()));
    r.put('parent Note__c (last writer wins)', [SELECT Note__c FROM StressNode__c WHERE Id = :parent.Id].Note__c);
} catch (Exception e) {
    r.put('exception', e.getTypeName() + ': ' + e.getMessage().left(300));
}
Database.rollback(sp);
StressRegistry.clear();
StressProbe.emit('c8-shared-merge-100', r);
