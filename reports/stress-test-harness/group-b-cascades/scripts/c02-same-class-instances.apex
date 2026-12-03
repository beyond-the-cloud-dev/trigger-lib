Map<String, Object> r = new Map<String, Object>();
StressNode__c node = new StressNode__c(Name = 'stamp', Value__c = 1);
insert node;
for (String variant : new List<String>{ 'unguarded', 'guarded' }) {
    Savepoint sp = Database.setSavepoint();
    try {
        List<Object> handlers = new List<Object>();
        for (String marker : new List<String>{ 'A', 'B', 'C', 'D', 'E' }) {
            if (variant == 'unguarded') {
                handlers.add(new StressStampPopulator(marker));
            } else {
                handlers.add(new StressStampGuardedPopulator(marker));
            }
        }
        StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_UPDATE, handlers);
        Integer logBefore = StressLogger.logCalls;
        update new StressNode__c(Id = node.Id, Value__c = 2);
        r.put(variant + ' trail after ONE update', [SELECT Trail__c FROM StressNode__c WHERE Id = :node.Id].Trail__c);
        r.put(variant + ' errors logged', StressLogger.logCalls - logBefore);
    } catch (Exception e) {
        r.put(variant + ' exception', e.getMessage());
    }
    Database.rollback(sp);
}
StressProbe.emit('c02-same-class-instances', r);
