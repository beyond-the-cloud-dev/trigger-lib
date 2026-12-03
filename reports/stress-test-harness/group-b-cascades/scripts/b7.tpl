Map<String, Object> r = new Map<String, Object>();
StressConfig.knobs.put('watchGuard', __GUARD__);
Integer parentCount = __PARENTS__;
Integer childCount = __CHILDREN__;
Boolean interleaved = __INTERLEAVED__;
r.put('setup', 'parents=' + parentCount + ' children=' + childCount + ' interleaved=' + interleaved + ' watchGuard=' + __GUARD__);
Savepoint sp = Database.setSavepoint();
try {
    List<StressNode__c> parents = new List<StressNode__c>();
    for (Integer i = 0; i < parentCount; i++) {
        parents.add(new StressNode__c(Name = 'parent' + i, Rollup__c = 0));
    }
    insert parents;
    List<StressNode__c> children = new List<StressNode__c>();
    for (Integer i = 0; i < childCount; i++) {
        Integer parentIndex = interleaved ? Math.mod(i, parentCount) : i / (childCount / parentCount);
        children.add(new StressNode__c(Name = 'child' + i, Status__c = 'ROLLUP', Parent__c = parents[parentIndex].Id));
    }
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressRollupWriter.class });
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_UPDATE, new List<Object>{ StressWatchDispatcher.class, StressWatchGuardedDispatcher.class });
    Integer runsBefore = StressProbe.runs;
    Map<String, Object> before = StressProbe.limitsNow();
    insert children;
    r.put('delta', StressProbe.diff(before, StressProbe.limitsNow()));
    List<Object> rollups = new List<Object>();
    for (StressNode__c parent : [SELECT Rollup__c FROM StressNode__c WHERE Id IN :parents]) {
        rollups.add(parent.Rollup__c);
    }
    r.put('parentRollups', rollups);
} catch (Exception e) {
    r.put('exception', e.getTypeName() + ': ' + e.getMessage().left(500));
}
Database.rollback(sp);
r.put('loggerEntriesSample', StressLogger.entries.size() > 3 ? new List<String>{ StressLogger.entries[0], StressLogger.entries[StressLogger.entries.size() - 1] } : StressLogger.entries);
StressLogger.entries.clear();
StressProbe.emit('b7', r);
