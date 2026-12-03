Map<String, Object> r = new Map<String, Object>();
Integer size = 10000 false;
Boolean plainOnly = ;
if (!plainOnly) {
    List<Object> handlers = new List<Object>();
    handlers.addAll(StressRegistry.family('StressVals', 'V', 5));
    handlers.add(StressHeapProbe.class);
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_DELETE, handlers);
} else {
    StressPlain.active = true;
}
List<StressNode__c> rows = new List<StressNode__c>();
for (StressNode__c row : [SELECT Id FROM StressNode__c WHERE Status__c = 'BULK' ORDER BY Level__c, Name LIMIT :size]) {
    rows.add(new StressNode__c(Id = row.Id));
}
StressProbe.debugRuns = true;
StressHeapProbe.reset();
Integer heapBeforeDml = Limits.getHeapSize();
StressProbe.note('size=' + size + ' plain=' + plainOnly + ' before delete: cpu=' + Limits.getCpuTime() + ' heap=' + heapBeforeDml);
Savepoint sp = Database.setSavepoint();
Map<String, Object> before = StressProbe.limitsNow();
delete rows;
Map<String, Object> delta = StressProbe.diff(before, StressProbe.limitsNow());
StressProbe.note('size=' + size + ' after delete: delta=' + JSON.serialize(delta) + ' peakHeapInTrigger=' + StressHeapProbe.peakHeap + ' probeSamples=' + StressHeapProbe.samples);
Database.rollback(sp);
r.put('size', size);
r.put('delta', delta);
r.put('peakHeapDeltaInTrigger', StressHeapProbe.peakHeap - heapBeforeDml);
r.put('probeSamples', StressHeapProbe.samples);
StressRegistry.clear();
StressProbe.emit('a6-delete-' + size + (plainOnly ? '-plain' : ''), r);
