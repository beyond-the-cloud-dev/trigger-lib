Map<String, Object> r = new Map<String, Object>();
Integer n = 100;
Integer childCount = 1000;
String family = 'StressParents';
String prefix = 'Q';

List<Object> handlersFor(String family, String prefix, Integer n) {
    List<Object> handlers = new List<Object>();
    Integer remaining = n;
    while (remaining > 0) {
        Integer take = Math.min(remaining, 200);
        handlers.addAll(StressRegistry.family(family, prefix, take));
        remaining -= take;
    }
    return handlers;
}

List<StressNode__c> parents = [SELECT Id FROM StressNode__c WHERE Status__c = 'A3MANY' ORDER BY Name];
StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, handlersFor(family, prefix, n));
List<StressNode__c> rows = new List<StressNode__c>();
for (Integer i = 0; i < childCount; i++) {
    rows.add(new StressNode__c(Name = 'a5-' + i, Parent__c = parents[Math.mod(i, 200)].Id));
}
StressProbe.debugRuns = true;
StressProbe.note('before insert: soql=' + Limits.getQueries() + ' queryRows=' + Limits.getQueryRows() + ' cpu=' + Limits.getCpuTime());
Savepoint sp = Database.setSavepoint();
Map<String, Object> before = StressProbe.limitsNow();
try {
    insert rows;
    r.put('outcome', 'SAVED');
} catch (Exception e) {
    r.put('outcome', e.getTypeName() + ': ' + e.getMessage());
}
r.put('delta', StressProbe.diff(before, StressProbe.limitsNow()));
Database.rollback(sp);
r.put('n', n);
r.put('children', childCount);
StressRegistry.clear();
StressProbe.emit('a5-' + family + '-' + n + '-' + childCount, r);
