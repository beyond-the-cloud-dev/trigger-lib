Map<String, Object> r = new Map<String, Object>();
Savepoint sp = Database.setSavepoint();
try {
    StressLogger.mode = 'SUMMARY';
    StressConfig.knobs.put('coeThrowEvery', 50);
    StressConfig.knobs.put('coeRegister', true);
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, StressRegistry.family('StressCoeWrites', 'E', 100));
    StressNode__c parent = new StressNode__c(Name = 'parent');
    insert parent;
    List<StressNode__c> rows = new List<StressNode__c>();
    for (Integer i = 0; i < 200; i++) {
        rows.add(new StressNode__c(Name = 'r' + i, Status__c = 'COE', Level__c = Math.mod(i, 200) + 1, Parent__c = parent.Id));
    }
    Integer logBefore = StressLogger.logCalls;
    Integer flushBefore = StressLogger.flushCalls;
    Map<String, Object> before = StressProbe.limitsNow();
    insert rows;
    r.put('delta', StressProbe.diff(before, StressProbe.limitsNow()));
    r.put('rowsSaved', [SELECT COUNT() FROM StressNode__c WHERE Status__c = 'COE']);
    r.put('parentNote', [SELECT Note__c FROM StressNode__c WHERE Id = :parent.Id].Note__c);
    r.put('logCallsDuringInsert', StressLogger.logCalls - logBefore);
    r.put('flushCallsDuringInsert', StressLogger.flushCalls - flushBefore);
} catch (Exception e) {
    r.put('exception', e.getTypeName() + ': ' + e.getMessage().left(300));
}
Database.rollback(sp);
StressRegistry.clear();
StressProbe.emit('c6-coe-SUMMARY-200', r);
