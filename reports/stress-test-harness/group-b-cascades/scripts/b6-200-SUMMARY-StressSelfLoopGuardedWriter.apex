Map<String, Object> r = new Map<String, Object>();
StressLogger.mode = 'SUMMARY';
StressConfig.knobs.put('loopGuard', 3);
Savepoint sp = Database.setSavepoint();
try {
    List<StressNode__c> nodes = new List<StressNode__c>();
    for (Integer i = 0; i < 200; i++) {
        nodes.add(new StressNode__c(Name = 'loop' + i, Status__c = 'LOOP', Counter__c = 0, Value__c = 0));
    }
    insert nodes;
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_UPDATE, new List<Object>{ StressSelfLoopGuardedWriter.class });
    StressProbe.debugRuns = true;
    for (StressNode__c node : nodes) {
        node.Value__c = 1;
    }
    Map<String, Object> before = StressProbe.limitsNow();
    StressProbe.note('before update heap=' + Limits.getHeapSize() + ' cpu=' + Limits.getCpuTime());
    try {
        update nodes;
        r.put('update', 'succeeded');
    } catch (Exception e) {
        r.put('update', 'failed');
        r.put('exception', e.getTypeName() + ': ' + e.getMessage().left(300));
        r.put('depthExceeded', e.getMessage().contains('maximum trigger depth exceeded'));
    }
    r.put('delta', StressProbe.diff(before, StressProbe.limitsNow()));
    StressNode__c sample = [SELECT Counter__c FROM StressNode__c WHERE Id = :nodes[0].Id];
    r.put('sampleCounterAfter', sample.Counter__c);
} catch (Exception e) {
    r.put('outerException', e.getTypeName() + ': ' + e.getMessage().left(500));
}
Database.rollback(sp);
StressLogger.entries.clear();
StressProbe.emit('b6-200-SUMMARY-StressSelfLoopGuardedWriter', r);
