Map<String, Object> r = new Map<String, Object>();
StressConfig.knobs.put('watchField', StressNode__c.Value__c);
StressConfig.knobs.put('watchGuard', 3);
Savepoint sp = Database.setSavepoint();
try {
    StressNode__c node = new StressNode__c(Name = 'gated', Value__c = 0);
    insert node;
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_UPDATE, new List<Object>{ StressWatchDispatcher.class, StressWatchGuardedDispatcher.class });
    List<String> steps = new List<String>();
    for (Integer step = 1; step <= 3; step++) {
        update new StressNode__c(Id = node.Id, Value__c = step);
        steps.add('Value change ' + step + ': watch=' + StressProbe.get('watch.qualified') + ' guarded=' + StressProbe.get('watchGuarded.qualified') + ' logCalls=' + StressLogger.logCalls);
    }
    for (Integer step = 1; step <= 2; step++) {
        update new StressNode__c(Id = node.Id, Note__c = 'unrelated ' + step);
        steps.add('Note-only change ' + step + ' (predicate false): watch=' + StressProbe.get('watch.qualified') + ' guarded=' + StressProbe.get('watchGuarded.qualified') + ' logCalls=' + StressLogger.logCalls);
    }
    r.put('steps', steps);
} catch (Exception e) {
    r.put('exception', e.getTypeName() + ': ' + e.getMessage().left(500));
}
Database.rollback(sp);
StressProbe.emit('b9b-change-gate-arrivals', r);
