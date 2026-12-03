Map<String, Object> r = new Map<String, Object>();
Savepoint sp = Database.setSavepoint();
List<StressNode__c> rows = new List<StressNode__c>();
for (Integer i = 0; i < 200; i++) {
    rows.add(new StressNode__c(Name = 'e' + i));
}
insert rows;
List<TriggerTypes.TriggerRecord> records = TriggerTypes.toTriggerRecords(rows, rows);
Integer c0 = Limits.getCpuTime();
for (Integer e = 0; e < 200; e++) {
    Set<Id> ids = new Set<Id>();
    for (TriggerTypes.TriggerRecord record : records) {
        if (record.getId() != null) {
            ids.add(record.getId());
        }
    }
}
Integer c1 = Limits.getCpuTime();
for (Integer e = 0; e < 200; e++) {
    Exception thrown = new TriggerTypes.TriggerLibException('StressSelfLoopWriter reached the recursion depth of 3 on record ' + rows[e].Id + ' in after update.');
}
Integer c2 = Limits.getCpuTime();
StressLogger.mode = 'DOC';
List<String> joined = new List<String>();
for (Integer e = 0; e < 200; e++) {
    Set<Id> ids = new Set<Id>();
    for (StressNode__c row : rows) {
        ids.add(row.Id);
    }
    joined.add(String.join(new List<Id>(ids), ','));
}
Integer c3 = Limits.getCpuTime();
r.put('200 errors: chunk record-Id sets (library TriggerError.setRecordIds equivalent) ms', c1 - c0);
r.put('200 errors: TriggerLibException construction ms', c2 - c1);
r.put('200 errors: DOC logger String.join of 200 Ids ms', c3 - c2);
r.put('heap of 200 joined Id strings bytes', Limits.getHeapSize());
Database.rollback(sp);
StressProbe.emit('b6-error-cost', r);
