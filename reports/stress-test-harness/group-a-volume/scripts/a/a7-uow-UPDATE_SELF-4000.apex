Map<String, Object> r = new Map<String, Object>();
Integer size = 4000;
String mode = 'UPDATE_SELF';
StressConfig.writerMode = mode;
StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressWrites.W001.class });
List<StressNode__c> rows = new List<StressNode__c>();
for (Integer i = 0; i < size; i++) {
    rows.add(new StressNode__c(Name = 'a7-' + i));
}
Integer heapBefore = Limits.getHeapSize();
Savepoint sp = Database.setSavepoint();
Map<String, Object> before = StressProbe.limitsNow();
insert rows;
Map<String, Object> delta = StressProbe.diff(before, StressProbe.limitsNow());
Database.rollback(sp);
rows = null;
Integer heapAfterReleasingRows = Limits.getHeapSize();
DML.Result stored = DML.retrieveResultFor('triggerUow');
Integer storedRecords = 0;
Integer storedRecordResults = 0;
Integer storedSuccesses = 0;
for (DML.OperationResult operationResult : stored.all()) {
    storedRecords += operationResult.records().size();
    storedRecordResults += operationResult.recordResults().size();
    storedSuccesses += operationResult.successes().size();
}
r.put('size', size);
r.put('mode', mode);
r.put('delta', delta);
r.put('heapBeforeStatement', heapBefore);
r.put('heapAfterRowsReleased', heapAfterReleasingRows);
r.put('storedRecords', storedRecords);
r.put('storedRecordResults', storedRecordResults);
r.put('storedSuccesses', storedSuccesses);
StressRegistry.clear();
StressProbe.emit('a7-uow-' + mode + '-' + size, r);
