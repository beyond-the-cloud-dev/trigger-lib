Map<String, Object> r = new Map<String, Object>();
StressPlain.active = true;
List<String> rows = new List<String>();
for (Integer n : new List<Integer>{ 200, 400, 800, 1600 }) {
    Savepoint sp = Database.setSavepoint();
    List<StressNode__c> plainRows = new List<StressNode__c>();
    List<StressNode__c> uowRows = new List<StressNode__c>();
    for (Integer i = 0; i < n; i++) {
        plainRows.add(new StressNode__c(Name = 'p' + i, Level__c = 1, Status__c = 'X'));
        uowRows.add(new StressNode__c(Name = 'u' + i, Level__c = 1, Status__c = 'X'));
    }
    Integer cpu0 = Limits.getCpuTime();
    insert plainRows;
    Integer cpu1 = Limits.getCpuTime();
    DML.Committable unit = new DML().combineOnDuplicate().systemMode().withoutSharing().identifier('benchUow');
    for (StressNode__c row : uowRows) {
        unit.toInsert(row);
    }
    Integer cpu2 = Limits.getCpuTime();
    unit.commitWork();
    Integer cpu3 = Limits.getCpuTime();
    rows.add('n=' + n + ' plainInsert=' + (cpu1 - cpu0) + 'ms uowRegister=' + (cpu2 - cpu1) + 'ms uowCommit=' + (cpu3 - cpu2) + 'ms');
    Database.rollback(sp);
}
r.put('commitScaling', rows);
StressProbe.emit('b3-commit-scaling', r);
