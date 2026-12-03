Map<String, Object> r = new Map<String, Object>();
Integer size = 10000;
Boolean plainOnly = false;
StressProbe.sampleHeapAtRunStart = false;
StressConfig.populatorMode = 'COUNT';
StressConfig.writerMode = 'NOOP';
if (!plainOnly) {
    List<Object> before = new List<Object>();
    before.addAll(StressRegistry.family('StressPops', 'P', 3));
    before.addAll(StressRegistry.family('StressVals', 'V', 2));
    List<Object> after = new List<Object>();
    after.addAll(StressRegistry.family('StressWrites', 'W', 3));
    after.addAll(StressRegistry.family('StressDisps', 'D', 2));
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_UPDATE, before);
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_UPDATE, after);
} else {
    StressPlain.active = true;
    StressPlain.populators = 3;
    StressPlain.validators = 2;
    StressPlain.noopWriters = 3;
    StressPlain.dispatchers = 2;
}
List<StressNode__c> rows = new List<StressNode__c>();
for (StressNode__c row : [SELECT Id FROM StressNode__c WHERE Status__c = 'BULK' ORDER BY Level__c, Name LIMIT :size]) {
    rows.add(new StressNode__c(Id = row.Id, Value__c = 3));
}
StressProbe.debugRuns = false;
Integer heapBeforeDml = Limits.getHeapSize();
StressProbe.note('size=' + size + ' plain=' + plainOnly + ' before update: cpu=' + Limits.getCpuTime() + ' heap=' + heapBeforeDml + ' soql=' + Limits.getQueries());
Savepoint sp = Database.setSavepoint();
Map<String, Object> before = StressProbe.limitsNow();
update rows;
Map<String, Object> delta = StressProbe.diff(before, StressProbe.limitsNow());
StressProbe.note('size=' + size + ' after update: delta=' + JSON.serialize(delta) + ' heapNow=' + Limits.getHeapSize());
Integer wrong = 0;
for (StressNode__c row : [SELECT Counter__c FROM StressNode__c WHERE Id IN :rows]) {
    if (row.Counter__c != (plainOnly ? 3 : 3)) {
        wrong++;
    }
}
Database.rollback(sp);
r.put('size', size);
r.put('plain', plainOnly);
r.put('delta', delta);
r.put('heapBeforeDml', heapBeforeDml);
r.put('retainedAfterStatement', (Integer) delta.get('heap'));
r.put('wrongCounters', wrong);
r.put('dispatched', StressProbe.get('dispatcher.records'));
StressRegistry.clear();
StressProbe.emit('a6-update-mix-' + size + (plainOnly ? '-plain' : ''), r);
