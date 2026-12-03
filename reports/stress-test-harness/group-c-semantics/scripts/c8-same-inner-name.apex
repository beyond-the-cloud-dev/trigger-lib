Map<String, Object> r = new Map<String, Object>();
List<String> cases = new List<String>{ 'CONTROL_distinct_names', 'SAME_INNER_NAME_two_outer_classes' };
for (String c : cases) {
    Savepoint sp = Database.setSavepoint();
    Integer logBefore = StressLogger.logCalls;
    Integer entriesBefore = StressLogger.entries.size();
    Map<String, Object> out = new Map<String, Object>();
    try {
        StressRegistry.clear();
        StressConfig.knobs.put('sameNameGuard', 1);
        StressConfig.knobs.put('stampGuard', 1);
        StressNode__c node = new StressNode__c(Name = 'n', Value__c = 1);
        insert node;
        List<Object> handlers = c.startsWith('CONTROL') ? new List<Object>{ new StressStampGuardedPopulator('StressStampGuardedPopulator;'), StressSalesRules.StampPopulator.class } : new List<Object>{ StressSalesRules.StampPopulator.class, StressServiceRules.StampPopulator.class };
        StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_UPDATE, handlers);
        update new StressNode__c(Id = node.Id, Value__c = 2);
        out.put('Trail__c after the FIRST update (both handlers should stamp)', [SELECT Trail__c FROM StressNode__c WHERE Id = :node.Id].Trail__c);
        out.put('logger entries', StressLogger.logCalls - logBefore);
        List<String> newEntries = new List<String>();
        for (Integer i = entriesBefore; i < StressLogger.entries.size(); i++) {
            newEntries.add(StressLogger.entries[i]);
        }
        out.put('entries', newEntries);
    } catch (Exception e) {
        out.put('exception', e.getTypeName() + ': ' + e.getMessage().left(400));
    }
    Database.rollback(sp);
    r.put(c, out);
}
StressRegistry.clear();
StressProbe.emit('c8-same-inner-name', r);
