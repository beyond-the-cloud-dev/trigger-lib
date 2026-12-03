Map<String, Object> r = new Map<String, Object>();
StressConfig.knobs.put('watchField', StressNode__c.Value__c);
StressConfig.knobs.put('watchGuard', 3);
Savepoint sp = Database.setSavepoint();
try {
    StressNode__c node = new StressNode__c(Name = 'stepper', Value__c = 0);
    insert node;
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_UPDATE, new List<Object>{ StressWatchDispatcher.class, StressWatchGuardedDispatcher.class });
    List<String> steps = new List<String>();
    for (Integer step = 1; step <= 5; step++) {
        update new StressNode__c(Id = node.Id, Value__c = step);
        steps.add('step' + step + ': watch=' + StressProbe.get('watch.qualified') + ' guarded=' + StressProbe.get('watchGuarded.qualified') + ' logCalls=' + StressLogger.logCalls + ' flushCalls=' + StressLogger.flushCalls);
    }
    r.put('steps', steps);
} catch (Exception e) {
    r.put('exception', e.getTypeName() + ': ' + e.getMessage().left(500));
}
Database.rollback(sp);
StressProbe.emit('b9-sequential-updates', r);
