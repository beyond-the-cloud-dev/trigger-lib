Map<String, Object> r = new Map<String, Object>();
Integer size = 10000;
Integer validators = 5;
Boolean plainOnly = false;
StressHeapProbe.sampleHeap = true;
if (!plainOnly) {
    List<Object> handlers = new List<Object>(); StressHeapProbe.sampleEvery = 2500;
    handlers.addAll(StressRegistry.family('StressVals', 'V', validators)); handlers.add(StressHeapProbe.class);
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_DELETE, handlers);
} else {
    StressPlain.active = true;
    StressPlain.deleteValidators = validators;
}
List<StressNode__c> rows = new List<StressNode__c>();
for (StressNode__c row : [SELECT Id FROM StressNode__c WHERE Status__c = 'BULK' ORDER BY Level__c, Name LIMIT :size]) {
    rows.add(new StressNode__c(Id = row.Id));
}
StressProbe.debugRuns = true;
StressHeapProbe.reset();
Integer heapBeforeDml = Limits.getHeapSize();
Integer cpuBeforeDml = Limits.getCpuTime();
StressProbe.note('size=' + size + ' validators=' + validators + ' plain=' + plainOnly + ' before delete: cpu=' + cpuBeforeDml + ' heap=' + heapBeforeDml);
Savepoint sp = Database.setSavepoint();
Map<String, Object> before = StressProbe.limitsNow();
delete rows;
Map<String, Object> delta = StressProbe.diff(before, StressProbe.limitsNow());
StressProbe.note('size=' + size + ' after delete: delta=' + JSON.serialize(delta) + ' probeFirstCpu=' + StressHeapProbe.firstCpu + ' probeLastCpu=' + StressHeapProbe.lastCpu + ' peakHeapInTrigger=' + StressHeapProbe.peakHeap + ' samples=' + StressHeapProbe.samples + ' cpuNow=' + Limits.getCpuTime());
Database.rollback(sp);
r.put('size', size);
r.put('validators', validators);
r.put('delta', delta);
r.put('cpuBeforeDml', cpuBeforeDml);
r.put('probeFirstCpu', StressHeapProbe.firstCpu);
r.put('probeLastCpu', StressHeapProbe.lastCpu);
r.put('peakHeapInTrigger', StressHeapProbe.peakHeap);
StressRegistry.clear();
StressProbe.emit('a6-delete2', r);
