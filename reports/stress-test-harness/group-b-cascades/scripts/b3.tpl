Map<String, Object> r = new Map<String, Object>();
String mode = '__MODE__';
StressConfig.maxLevel = __MAX__;
StressConfig.fanOut = __FAN__;
Integer rootCount = __ROOTS__;
r.put('setup', mode + ' roots=' + rootCount + ' fanOut=' + StressConfig.fanOut + ' maxLevel=' + StressConfig.maxLevel);
if (mode == 'PLAIN') {
    StressPlain.active = true;
    StressPlain.cascade = true;
} else {
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressCascadeWriter.class });
}
StressProbe.debugRuns = true;
Savepoint sp = Database.setSavepoint();
try {
    List<StressNode__c> roots = new List<StressNode__c>();
    for (Integer i = 0; i < rootCount; i++) {
        roots.add(new StressNode__c(Name = 'L0', Level__c = 0, Status__c = 'CASCADE'));
    }
    Map<String, Object> before = StressProbe.limitsNow();
    StressProbe.note('start ' + JSON.serialize(before));
    try {
        insert roots;
        r.put('insert', 'succeeded');
    } catch (Exception e) {
        r.put('insert', 'failed');
        r.put('exception', e.getTypeName() + ': ' + e.getMessage().left(300));
    }
    Map<String, Object> after = StressProbe.limitsNow();
    r.put('delta', StressProbe.diff(before, after));
    Integer total = [SELECT COUNT() FROM StressNode__c WHERE Status__c = 'CASCADE'];
    r.put('persistedNodes', total);
} catch (Exception e) {
    r.put('outerException', e.getTypeName() + ': ' + e.getMessage().left(500));
}
Database.rollback(sp);
StressProbe.emit('b3', r);
