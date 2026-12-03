Map<String, Object> r = new Map<String, Object>();
StressProbe.debugRuns = true;
StressConfig.maxLevel = 6;
StressConfig.fanOut = __FAN__;
StressConfig.throwAtLevel = 4;
StressConfig.continueOnErrorLevel = __COE__;
StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressCascadeWriter.class, StressCascadeWriterCOE.class });
Savepoint sp = Database.setSavepoint();
try {
    try {
        insert new StressNode__c(Name = 'L0', Level__c = 0, Status__c = 'CASCADE');
        r.put('topLevelSave', 'succeeded');
    } catch (Exception e) {
        String message = e.getMessage();
        r.put('topLevelSave', 'failed');
        r.put('exceptionType', e.getTypeName());
        r.put('exceptionLength', message.length());
        r.put('exceptionFull', message.left(4000));
        r.put('mentionsHandler', message.contains('StressCascadeWriter'));
        r.put('mentionsLevel4', message.contains('level 4'));
        r.put('executionOfAfterInsertMentions', message.countMatches('execution of AfterInsert'));
    }
    Map<String, Object> nodesByLevel = new Map<String, Object>();
    for (StressNode__c row : [SELECT Level__c FROM StressNode__c WHERE Status__c = 'CASCADE' LIMIT 50000]) {
        String levelKey = String.valueOf(row.Level__c?.intValue());
        nodesByLevel.put(levelKey, ((Integer) nodesByLevel.get(levelKey) ?? 0) + 1);
    }
    r.put('persistedNodesByLevel', nodesByLevel);
} catch (Exception e) {
    r.put('outerException', e.getTypeName() + ': ' + e.getMessage().left(500));
}
Database.rollback(sp);
r.put('allLoggerEntries', StressLogger.entries);
StressProbe.emit('b4b5-coe__COE__-fan__FAN__', r);
