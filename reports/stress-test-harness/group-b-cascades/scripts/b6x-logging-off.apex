Map<String, Object> r = new Map<String, Object>();
StressLogger.mode = 'DOC';
StressConfig.knobs.put('loopGuard', null);
StressConfig.knobs.put('noteLoopGuard', null);
Savepoint sp = Database.setSavepoint();
try {
    List<StressNode__c> nodes = new List<StressNode__c>();
    for (Integer i = 0; i < 200; i++) {
        nodes.add(new StressNode__c(Name = 'loop' + i, Status__c = 'LOOP', Counter__c = 0, Value__c = 0));
    }
    insert nodes;
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_UPDATE, new List<Object>{ StressSelfLoopGuardedWriter.class, StressSelfLoopNoteGuardedWriter.class });
    StressProbe.debugRuns = true;
    for (StressNode__c node : nodes) {
        node.Value__c = 1;
    }
    Map<String, Object> before = StressProbe.limitsNow();
    try {
        update nodes;
        r.put('update', 'succeeded');
    } catch (Exception e) {
        r.put('update', 'failed (caught)');
        r.put('exception', e.getTypeName() + ': ' + e.getMessage().left(200));
    }
    r.put('delta', StressProbe.diff(before, StressProbe.limitsNow()));
} catch (Exception e) {
    r.put('outerException', e.getTypeName() + ': ' + e.getMessage().left(300));
}
Database.rollback(sp);
StressLogger.entries.clear();
StressProbe.emit('b6x-StressSelfLoopGuardedWriter-StressSelfLoopNoteGuardedWriter', r);
