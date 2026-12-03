Map<String, Object> r = new Map<String, Object>();
StressProbe.debugRuns = true;
StressConfig.maxLevel = __MAX__;
StressConfig.fanOut = 1;
r.put('maxLevel', StressConfig.maxLevel);
StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressCascadeWriter.class });
Savepoint sp = Database.setSavepoint();
try {
    StressNode__c root = new StressNode__c(Name = 'L0', Level__c = 0, Status__c = 'CASCADE');
    Map<String, Object> before = StressProbe.limitsNow();
    try {
        insert root;
        r.put('inserted', true);
    } catch (Exception e) {
        String message = e.getMessage();
        r.put('exceptionType', e.getTypeName());
        r.put('exceptionLength', message.length());
        r.put('exceptionHead', message.left(700));
        r.put('exceptionTail', message.right(500));
        r.put('depthExceededMentions', message.countMatches('maximum trigger depth exceeded'));
        r.put('executionOfAfterInsertMentions', message.countMatches('execution of AfterInsert'));
        r.put('handlerNameMentions', message.countMatches('StressCascadeWriter'));
    }
    r.put('delta', StressProbe.diff(before, StressProbe.limitsNow()));
    Map<String, Object> nodesByLevel = new Map<String, Object>();
    for (StressNode__c row : [SELECT Level__c FROM StressNode__c WHERE Status__c = 'CASCADE' LIMIT 50000]) {
        String levelKey = String.valueOf(row.Level__c?.intValue());
        nodesByLevel.put(levelKey, ((Integer) nodesByLevel.get(levelKey) ?? 0) + 1);
    }
    r.put('nodesByLevel', nodesByLevel);
} catch (Exception e) {
    r.put('outerException', e.getTypeName() + ': ' + e.getMessage().left(500));
}
Database.rollback(sp);
StressProbe.emit('b1-depth-' + StressConfig.maxLevel, r);
