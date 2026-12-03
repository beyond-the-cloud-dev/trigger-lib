Map<String, Object> r = new Map<String, Object>();
Integer count = 1200;
StressPlain.active = true;
List<StressNode__c> anchors = [SELECT Id FROM StressNode__c WHERE Status__c = 'BULK' AND Level__c < 10];
Integer c0;

List<SObject> build(String kind, Integer count, List<StressNode__c> anchors) {
    List<SObject> rows = new List<SObject>();
    for (Integer i = 0; i < count; i++) {
        if (kind == 'TASK') {
            rows.add(new Task(WhatId = anchors[i].Id, Subject = 'W001', ActivityDate = Date.today()));
        } else {
            rows.add(new StressNode__c(Name = 'W001', Parent__c = anchors[i].Id, Status__c = 'LEAF'));
        }
    }
    return rows;
}

for (String kind : new List<String>{ 'NODE', 'TASK' }) {
    for (Integer pass = 0; pass < 2; pass++) {
        List<SObject> rows = build(kind, count, anchors);
        Savepoint sp = Database.setSavepoint();
        c0 = Limits.getCpuTime();
        insert rows;
        r.put(kind + ' pass' + pass + ' plain insert', Limits.getCpuTime() - c0);
        Database.rollback(sp);

        rows = build(kind, count, anchors);
        sp = Database.setSavepoint();
        Integer heap0 = Limits.getHeapSize();
        DML.Committable unit = new DML().combineOnDuplicate().systemMode().withoutSharing().identifier('microInsert' + kind + pass);
        c0 = Limits.getCpuTime();
        for (SObject row : rows) {
            unit.toInsert(row);
        }
        Integer registration = Limits.getCpuTime() - c0;
        c0 = Limits.getCpuTime();
        unit.commitWork();
        Integer commitCpu = Limits.getCpuTime() - c0;
        rows = null;
        r.put(kind + ' pass' + pass + ' DML Lib register', registration);
        r.put(kind + ' pass' + pass + ' DML Lib commitWork', commitCpu);
        r.put(kind + ' pass' + pass + ' retained heap after commit (results under identifier)', Limits.getHeapSize() - heap0);
        Database.rollback(sp);
    }
}
r.put('count', count);
r.put('dmlRowsUsed', Limits.getDmlRows());
StressProbe.emit('a4-dmllib-insert-micro', r);
