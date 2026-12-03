Map<String, Object> r = new Map<String, Object>();
StressProbe.sampleHeapAtRunStart = false;
StressLogger.sampleHeap = false;
StressLogger.mode = 'SUMMARY';
Integer k = 20;
Integer passes = 4;
StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_UPDATE, StressRegistry.family('StressDisps', 'D', k));
List<StressNode__c> base = [SELECT Id FROM StressNode__c WHERE Status__c = 'BULK' AND Level__c = 20];
List<Object> perUpdate = new List<Object>();
for (Integer pass = 1; pass <= passes; pass++) {
    List<StressNode__c> rows = new List<StressNode__c>();
    for (StressNode__c b : base) {
        rows.add(new StressNode__c(Id = b.Id, Value__c = pass));
    }
    Integer logs0 = StressLogger.logCalls;
    Integer heap0 = Limits.getHeapSize();
    StressLogger.heapAtLastLog = 0;
    Savepoint sp = Database.setSavepoint();
    Integer cpu0 = Limits.getCpuTime();
    update rows;
    Integer cpu = Limits.getCpuTime() - cpu0;
    Database.rollback(sp);
    Map<String, Object> row = new Map<String, Object>{
        'pass' => pass, 'cpu' => cpu, 'logCalls' => StressLogger.logCalls - logs0, 'docBufferPeak' => StressLogger.docBufferPeak,
        'maxRecordIdsPerError' => StressLogger.maxRecordIdsPerError, 'heapAtLastLogMinusStart' => (StressLogger.heapAtLastLog == 0 ? null : StressLogger.heapAtLastLog - heap0)
    };
    perUpdate.add(row);
    StressProbe.note('k=' + k + ' mode=' + StressLogger.mode + ' ' + JSON.serialize(row));
}
r.put('perUpdate', perUpdate);
r.put('k', k);
StressRegistry.clear();
StressLogger.entries.clear();
StressProbe.emit('a8-depthlog', r);
