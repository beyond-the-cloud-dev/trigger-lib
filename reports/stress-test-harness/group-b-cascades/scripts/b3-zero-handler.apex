Map<String, Object> r = new Map<String, Object>();
StressPlain.active = false;
StressRegistry.clear();
List<String> zero = new List<String>();
for (String mode : new List<String>{ 'PLAIN', 'LIB', 'PLAIN', 'LIB' }) {
    StressPlain.active = mode == 'PLAIN';
    Savepoint sp = Database.setSavepoint();
    Integer cpuStart = Limits.getCpuTime();
    for (Integer batchIndex = 0; batchIndex < 10; batchIndex++) {
        List<StressNode__c> batchRows = new List<StressNode__c>();
        for (Integer i = 0; i < 200; i++) {
            batchRows.add(new StressNode__c(Name = 'z' + i, Status__c = 'X'));
        }
        insert batchRows;
    }
    zero.add(mode + ' 10 inserts x 200 rows, no handlers: ' + (Limits.getCpuTime() - cpuStart) + 'ms');
    Database.rollback(sp);
}
r.put('zeroHandlerCost', zero);
StressProbe.emit('b3-zero-handler', r);
