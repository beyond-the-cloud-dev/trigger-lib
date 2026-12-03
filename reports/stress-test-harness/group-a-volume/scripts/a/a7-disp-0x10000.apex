Map<String, Object> r = new Map<String, Object>();
Integer size = 10000;
Integer k = 0;
if (k > 0) {
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_UPDATE, StressRegistry.family('StressDisps', 'D', k));
}
List<StressNode__c> rows = new List<StressNode__c>();
for (StressNode__c row : [SELECT Id FROM StressNode__c WHERE Status__c = 'BULK' ORDER BY Level__c, Name LIMIT :size]) {
    rows.add(new StressNode__c(Id = row.Id, Value__c = 5));
}
Integer heapBefore = Limits.getHeapSize();
Savepoint sp = Database.setSavepoint();
Map<String, Object> before = StressProbe.limitsNow();
update rows;
Map<String, Object> delta = StressProbe.diff(before, StressProbe.limitsNow());
Database.rollback(sp);
rows = null;
Integer heapAfterReleasingRows = Limits.getHeapSize();
r.put('size', size);
r.put('k', k);
r.put('delta', delta);
r.put('heapBeforeStatement', heapBefore);
r.put('heapAfterStatementAndRowsReleased', heapAfterReleasingRows);
r.put('retainedBytes', (Integer) delta.get('heap'));
r.put('bytesPerEntry', k == 0 ? null : ((Decimal) (Integer) delta.get('heap')).divide(k * size, 2));
r.put('dispatched', StressProbe.get('dispatcher.records'));
StressRegistry.clear();
StressProbe.emit('a7-disp-' + k + 'x' + size, r);
