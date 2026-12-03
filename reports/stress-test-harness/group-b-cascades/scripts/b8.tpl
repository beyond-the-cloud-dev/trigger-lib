Map<String, Object> r = new Map<String, Object>();
StressConfig.knobs.put('watchField', StressMaster__c.Detail_Count__c);
StressConfig.knobs.put('watchGuard', __GUARD__);
Integer masterCount = __MASTERS__;
Integer detailCount = __DETAILS__;
r.put('setup', 'masters=' + masterCount + ' details=' + detailCount + ' interleaved=true watchGuard=' + __GUARD__);
Savepoint sp = Database.setSavepoint();
try {
    List<StressMaster__c> masters = new List<StressMaster__c>();
    for (Integer i = 0; i < masterCount; i++) {
        masters.add(new StressMaster__c(Name = 'master' + i));
    }
    insert masters;
    List<StressDetail__c> details = new List<StressDetail__c>();
    for (Integer i = 0; i < detailCount; i++) {
        details.add(new StressDetail__c(Master__c = masters[Math.mod(i, masterCount)].Id, Amount__c = 1));
    }
    StressRegistry.register(StressMaster__c.SObjectType, System.TriggerOperation.AFTER_UPDATE, new List<Object>{ StressWatchDispatcher.class, StressWatchGuardedDispatcher.class });
    StressProbe.debugRuns = true;
    Map<String, Object> before = StressProbe.limitsNow();
    insert details;
    r.put('delta', StressProbe.diff(before, StressProbe.limitsNow()));
    List<Object> counts = new List<Object>();
    for (StressMaster__c master : [SELECT Detail_Count__c, Detail_Sum__c FROM StressMaster__c WHERE Id IN :masters]) {
        counts.add(master.Detail_Count__c);
    }
    r.put('masterDetailCounts', counts);
} catch (Exception e) {
    r.put('exception', e.getTypeName() + ': ' + e.getMessage().left(500));
}
Database.rollback(sp);
r.put('loggerEntriesSample', StressLogger.entries.size() > 3 ? new List<String>{ StressLogger.entries[0], StressLogger.entries[StressLogger.entries.size() - 1] } : StressLogger.entries);
StressLogger.entries.clear();
StressProbe.emit('b8', r);
