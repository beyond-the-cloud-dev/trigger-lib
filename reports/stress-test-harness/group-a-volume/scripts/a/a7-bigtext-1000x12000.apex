Map<String, Object> r = new Map<String, Object>();
Integer size = 1000;
Integer textSize = 12000;
StressConfig.knobs.put('textSize', textSize);
StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressBigTextWriter.class });
StressProbe.debugRuns = true;
List<StressNode__c> rows = new List<StressNode__c>();
for (Integer i = 0; i < size; i++) {
    rows.add(new StressNode__c(Name = 'a7b-' + i, Status__c = 'BIGTEXT'));
}
Integer heapBefore = Limits.getHeapSize();
Savepoint sp = Database.setSavepoint();
Map<String, Object> before = StressProbe.limitsNow();
insert rows;
Map<String, Object> delta = StressProbe.diff(before, StressProbe.limitsNow());
Database.rollback(sp);
rows = null;
Integer heapAfterReleasingRows = Limits.getHeapSize();
Integer stored = 0;
for (DML.OperationResult operationResult : DML.retrieveResultFor('triggerUow').updates()) {
    stored += operationResult.records().size();
}
r.put('size', size);
r.put('textSize', textSize);
r.put('delta', delta);
r.put('heapBeforeStatement', heapBefore);
r.put('heapAfterRowsReleased', heapAfterReleasingRows);
r.put('storedUpdatedRows', stored);
StressRegistry.clear();
StressProbe.emit('a7-bigtext-' + size + 'x' + textSize, r);
