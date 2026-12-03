Map<String, Object> r = new Map<String, Object>();
for (String variant : new List<String>{ 'naive-clear-after', 'clear-before' }) {
    Savepoint sp = Database.setSavepoint();
    Integer flushBefore = StressLogger.flushCalls;
    Integer logBefore = StressLogger.logCalls;
    StressLogger.flushInsertsMaster = true;
    StressLogger.clearBeforeInsert = variant == 'clear-before';
    StressLogger.maxFlushDepth = 0;
    StressLogger.pendingLogs = new List<String>();
    try {
        StressConfig.continueOnErrorLevel = 0;
        StressConfig.throwAtLevel = 0;
        StressConfig.maxLevel = 1;
        StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressCascadeWriterCOE.class });
        insert new StressNode__c(Name = 'swallowed error', Status__c = 'CASCADE', Level__c = 0);
        r.put(variant + ' outcome', 'SAVED, masters=' + [SELECT COUNT() FROM StressMaster__c WHERE Name LIKE 'log of%']);
    } catch (Exception e) {
        r.put(variant + ' outcome', e.getTypeName() + ': ' + e.getMessage().left(400));
    }
    r.put(variant + ' flushCalls', StressLogger.flushCalls - flushBefore);
    r.put(variant + ' logCalls', StressLogger.logCalls - logBefore);
    r.put(variant + ' maxFlushDepth', StressLogger.maxFlushDepth);
    StressLogger.flushInsertsMaster = false;
    StressRegistry.clear();
    Database.rollback(sp);
}
StressProbe.emit('l03-flush-reentry', r);
