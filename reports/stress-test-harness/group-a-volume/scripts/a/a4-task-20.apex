Map<String, Object> r = new Map<String, Object>();
List<Integer> ns = new List<Integer>{ 20 };
String mode = 'INSERT_TASK';
Boolean measurePlain = false;

List<Object> handlersFor(String family, String prefix, Integer n) {
    List<Object> handlers = new List<Object>();
    Integer remaining = n;
    while (remaining > 0) {
        Integer take = Math.min(remaining, 200);
        handlers.addAll(StressRegistry.family(family, prefix, take));
        remaining -= take;
    }
    return handlers;
}

List<StressNode__c> freshParents() {
    List<StressNode__c> rows = new List<StressNode__c>();
    for (Integer i = 0; i < 200; i++) {
        rows.add(new StressNode__c(Name = 'a4-' + i));
    }
    return rows;
}

Map<String, Object> viaUnitOfWork(String writerMode, Integer n) {
    StressRegistry.clear();
    StressConfig.writerMode = writerMode;
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, handlersFor('StressWrites', 'W', n));
    List<StressNode__c> parents = freshParents();
    Savepoint sp = Database.setSavepoint();
    Integer runs0 = StressProbe.runs;
    Map<String, Object> before = StressProbe.limitsNow();
    insert parents;
    Map<String, Object> delta = StressProbe.diff(before, StressProbe.limitsNow());
    delta.put('runs', StressProbe.runs - runs0);
    Integer children = writerMode == 'INSERT_TASK' ? [SELECT COUNT() FROM Task WHERE WhatId IN :parents] : [SELECT COUNT() FROM StressNode__c WHERE Parent__c IN :parents];
    delta.put('childrenSaved', children);
    Database.rollback(sp);
    return delta;
}

Map<String, Object> plainInsert(String writerMode, Integer n, Boolean keepWritersForCascade) {
    StressRegistry.clear();
    StressConfig.writerMode = writerMode;
    List<StressNode__c> parents = freshParents();
    Savepoint sp = Database.setSavepoint();
    insert parents;
    if (keepWritersForCascade) {
        StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, handlersFor('StressWrites', 'W', n));
    }
    List<SObject> children = new List<SObject>();
    for (Integer h = 1; h <= n; h++) {
        String name = 'W' + String.valueOf(Math.mod(h - 1, 200) + 1).leftPad(3, '0');
        for (StressNode__c parent : parents) {
            if (writerMode == 'INSERT_TASK') {
                children.add(new Task(WhatId = parent.Id, Subject = name, ActivityDate = Date.today()));
            } else {
                children.add(new StressNode__c(Name = name, Parent__c = parent.Id, Status__c = 'LEAF'));
            }
        }
    }
    Integer runs0 = StressProbe.runs;
    Map<String, Object> before = StressProbe.limitsNow();
    insert children;
    Map<String, Object> delta = StressProbe.diff(before, StressProbe.limitsNow());
    delta.put('runs', StressProbe.runs - runs0);
    Database.rollback(sp);
    return delta;
}

StressProbe.debugRuns = false;
for (Integer n : ns) {
    Map<String, Object> row = new Map<String, Object>();
    row.put('uow', viaUnitOfWork(mode, n));
    StressProbe.note(mode + ' N=' + n + ' uow ' + JSON.serialize(row.get('uow')) + ' cpuNow=' + Limits.getCpuTime());
    row.put('noop', viaUnitOfWork('NOOP', n));
    StressProbe.note(mode + ' N=' + n + ' noop ' + JSON.serialize(row.get('noop')) + ' cpuNow=' + Limits.getCpuTime());
    if (measurePlain) {
        row.put('plain', plainInsert(mode, n, mode == 'INSERT_LEAF'));
        StressProbe.note(mode + ' N=' + n + ' plain ' + JSON.serialize(row.get('plain')) + ' cpuNow=' + Limits.getCpuTime());
    }
    r.put('N=' + n, row);
}
StressRegistry.clear();
StressProbe.emit('a4-task-20', r);
