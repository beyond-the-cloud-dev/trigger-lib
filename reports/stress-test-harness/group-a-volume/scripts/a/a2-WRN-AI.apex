Map<String, Object> r = new Map<String, Object>();
String role = 'WRN-AI';
List<Integer> ns = new List<Integer>{ 0, 50, 200 };
List<Integer> repsByN = new List<Integer>{ 3, 2, 1 };
StressConfig.writerMode = 'NOOP';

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

Map<String, Object> measure(String role, Boolean plain, Integer n, Integer setNo) {
    StressRegistry.clear();
    StressPlain.active = plain;
    StressPlain.populators = 0;
    StressPlain.validators = role.startsWith('VAL') ? n : 0;
    StressPlain.noopWriters = role.startsWith('WRN') ? n : 0;
    StressPlain.dispatchers = role.startsWith('DSP') ? n : 0;
    Boolean isUpdate = role.endsWith('U');
    System.TriggerOperation op;
    List<Object> handlers;
    if (role.startsWith('VAL')) {
        handlers = handlersFor('StressVals', 'V', n);
        op = isUpdate ? System.TriggerOperation.BEFORE_UPDATE : System.TriggerOperation.BEFORE_INSERT;
    } else if (role.startsWith('WRN')) {
        handlers = handlersFor('StressWrites', 'W', n);
        op = isUpdate ? System.TriggerOperation.AFTER_UPDATE : System.TriggerOperation.AFTER_INSERT;
    } else {
        handlers = handlersFor('StressDisps', 'D', n);
        op = isUpdate ? System.TriggerOperation.AFTER_UPDATE : System.TriggerOperation.AFTER_INSERT;
    }
    if (!plain) {
        StressRegistry.register(StressNode__c.SObjectType, op, handlers);
    }
    List<StressNode__c> rows = new List<StressNode__c>();
    if (isUpdate) {
        for (StressNode__c row : [SELECT Id FROM StressNode__c WHERE Status__c = 'BULK' AND Level__c = :setNo]) {
            rows.add(new StressNode__c(Id = row.Id, Value__c = 7));
        }
    } else {
        for (Integer i = 0; i < 200; i++) {
            rows.add(new StressNode__c(Name = 'a2-' + i));
        }
    }
    Integer dispatched0 = StressProbe.get('dispatcher.records');
    Savepoint sp = Database.setSavepoint();
    Integer heap0 = Limits.getHeapSize();
    Integer cpu0 = Limits.getCpuTime();
    if (isUpdate) {
        update rows;
    } else {
        insert rows;
    }
    Integer cpu = Limits.getCpuTime() - cpu0;
    Integer heapAfter = Limits.getHeapSize() - heap0;
    Database.rollback(sp);
    StressPlain.active = false;
    return new Map<String, Object>{ 'cpu' => cpu, 'retainedHeapDelta' => heapAfter, 'dispatched' => StressProbe.get('dispatcher.records') - dispatched0 };
}

Integer setNo = 0;
measure(role, false, 1, setNo++);
measure(role, true, 1, 49);
for (Integer k = 0; k < ns.size(); k++) {
    Integer n = ns[k];
    List<Integer> libCpu = new List<Integer>();
    List<Integer> plainCpu = new List<Integer>();
    List<Object> retained = new List<Object>();
    List<Object> dispatched = new List<Object>();
    for (Integer rep = 0; rep < repsByN[k]; rep++) {
        Map<String, Object> lib = measure(role, false, n, setNo++);
        Map<String, Object> pl = measure(role, true, n, 49);
        libCpu.add((Integer) lib.get('cpu'));
        plainCpu.add((Integer) pl.get('cpu'));
        retained.add(lib.get('retainedHeapDelta'));
        dispatched.add(lib.get('dispatched') + '/' + pl.get('dispatched'));
    }
    Map<String, Object> row = new Map<String, Object>{ 'libCpu' => libCpu, 'plainCpu' => plainCpu, 'retained' => retained, 'dispatchedLibPlain' => dispatched };
    r.put(role + ' N=' + n, row);
    StressProbe.note(role + ' N=' + n + ' ' + JSON.serialize(row) + ' cpuNow=' + Limits.getCpuTime() + ' logCalls=' + StressLogger.logCalls);
}
StressRegistry.clear();
StressProbe.emit('a2-' + role, r);
