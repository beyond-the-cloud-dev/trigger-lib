Map<String, Object> r = new Map<String, Object>();
StressConfig.maxLevel = 15;
StressConfig.fanOut = 1;
StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressCascadeWriter.class });
Savepoint sp = Database.setSavepoint();
List<StressNode__c> roots = new List<StressNode__c>();
for (Integer i = 0; i < 200; i++) {
    roots.add(new StressNode__c(Name = 'L0', Level__c = 0, Status__c = 'CASCADE'));
}
Integer heapBefore = Limits.getHeapSize();
insert roots;
Integer heapAfter = Limits.getHeapSize();
Integer storedRecords = 0;
Integer storedResults = 0;
for (DML.OperationResult result : DML.retrieveResultFor('triggerUow').inserts()) {
    storedRecords += result.records().size();
    storedResults += result.recordResults().size();
}
r.put('heapRetainedAfterSave', heapAfter - heapBefore);
r.put('recordsHeldInDmlResultStore triggerUow', storedRecords);
r.put('recordResultsHeldInDmlResultStore triggerUow', storedResults);
r.put('bytesPerStoredRecord', storedRecords == 0 ? null : (heapAfter - heapBefore) / storedRecords);
Database.rollback(sp);
r.put('heapAfterRollback (store survives rollback)', Limits.getHeapSize() - heapBefore);
StressProbe.emit('b3-store-attribution', r);
