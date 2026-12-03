Map<String, Object> r = new Map<String, Object>();
StressLogger.mode = 'DOC';
Savepoint sp = Database.setSavepoint();
try {
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressFailingCOEWriter.class });
    insert new StressNode__c(Name = 'fail-before', Status__c = 'FAIL');
    r.put('p0 baseline logged save', new Map<String, Object>{ 'logCalls' => StressLogger.logCalls, 'flushCalls' => StressLogger.flushCalls, 'buffered' => StressLogger.docBuffer.size(), 'flushedRows' => StressLogger.flushedDocRows });

    StressConfig.maxLevel = 20;
    StressConfig.continueOnErrorLevel = 2;
    StressConfig.knobs.put('bypassLevel', 2);
    StressRegistry.clear();
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressCascadeWriter.class, StressBypassingDispatcher.class });
    try {
        insert new StressNode__c(Name = 'L0', Level__c = 0, Status__c = 'CASCADE');
        r.put('p1 depth insert', 'succeeded');
    } catch (Exception e) {
        r.put('p1 depth exception', e.getTypeName() + ': ' + e.getMessage().left(250));
    }
    r.put('p1 after caught depth failure', new Map<String, Object>{ 'logCalls' => StressLogger.logCalls, 'flushCalls' => StressLogger.flushCalls, 'buffered' => StressLogger.docBuffer.size(), 'bypassSet' => StressProbe.get('bypassDispatcher.set'), 'bypassFinallyRan' => StressProbe.get('bypassDispatcher.finally'), 'runs' => StressProbe.runs });

    StressRegistry.clear();
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressFailingCOEWriter.class });
    insert new StressNode__c(Name = 'fail-after', Status__c = 'FAIL');
    r.put('p2 later logged save', new Map<String, Object>{ 'logCalls' => StressLogger.logCalls, 'flushCalls' => StressLogger.flushCalls, 'buffered' => StressLogger.docBuffer.size(), 'flushedRows' => StressLogger.flushedDocRows });

    StressRegistry.clear();
    StressRegistry.add(StressNode__c.SObjectType, System.TriggerOperation.AFTER_UPDATE, StressWatchDispatcher.class);
    StressNode__c watched = new StressNode__c(Name = 'watched', Rollup__c = 0);
    insert watched;
    update new StressNode__c(Id = watched.Id, Rollup__c = 1);
    r.put('p3 watcher qualified after a nested bypass leaked (expect 1)', StressProbe.get('watch.qualified'));
    TriggerOrchestrator.bypass().clearFor(StressWatchDispatcher.class);
    update new StressNode__c(Id = watched.Id, Rollup__c = 2);
    r.put('p3 watcher qualified after clearFor at top level', StressProbe.get('watch.qualified'));

    StressRegistry.clear();
    StressConfig.knobs.put('watchField', StressNode__c.Counter__c);
    StressConfig.knobs.put('watchGuard', 3);
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_UPDATE, new List<Object>{ StressSelfLoopWriter.class, StressWatchGuardedDispatcher.class });
    StressNode__c loopNode = new StressNode__c(Name = 'loop', Status__c = 'LOOP', Counter__c = 0);
    insert loopNode;
    Integer logBeforeLoop = StressLogger.logCalls;
    try {
        update new StressNode__c(Id = loopNode.Id, Value__c = 1);
        r.put('p4 loop update', 'succeeded');
    } catch (Exception e) {
        r.put('p4 loop exception', e.getTypeName() + ': ' + e.getMessage().left(200));
    }
    r.put('p4 loop errors logged', StressLogger.logCalls - logBeforeLoop);
    r.put('p4 loop node after failed save', [SELECT Counter__c, Status__c FROM StressNode__c WHERE Id = :loopNode.Id]);
    r.put('p4 watchGuarded.qualified during failed save', StressProbe.get('watchGuarded.qualified'));

    StressRegistry.clear();
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_UPDATE, new List<Object>{ StressWatchGuardedDispatcher.class });
    Integer qualifiedBefore = StressProbe.get('watchGuarded.qualified');
    Integer logBefore = StressLogger.logCalls;
    update new StressNode__c(Id = loopNode.Id, Counter__c = 100);
    r.put('p5 legit update of the rolled-back record: watcher qualified (expect 1)', StressProbe.get('watchGuarded.qualified') - qualifiedBefore);
    r.put('p5 legit update errors logged', StressLogger.logCalls - logBefore);
    r.put('p5 final', new Map<String, Object>{ 'logCalls' => StressLogger.logCalls, 'flushCalls' => StressLogger.flushCalls, 'buffered' => StressLogger.docBuffer.size(), 'flushedRows' => StressLogger.flushedDocRows });
} catch (Exception e) {
    r.put('outerException', e.getTypeName() + ': ' + e.getMessage().left(500) + ' ' + e.getStackTraceString());
}
Database.rollback(sp);
StressProbe.emit('b2-after-depth-failure', r);
