Map<String, Object> r = new Map<String, Object>();
List<Integer> ns = new List<Integer>{ 10, 50 };
Boolean manyParents = true;
Boolean measureNoop = true;
Boolean withProbe = true;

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

Map<String, Object> measure(String mode, Integer n, Boolean manyParents, Boolean probe) {
    StressRegistry.clear();
    StressConfig.writerMode = mode;
    List<Object> handlers = handlersFor('StressWrites', 'W', n);
    if (probe) {
        handlers.add(StressHeapProbe.class);
        StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_UPDATE, new List<Object>{ StressHeapProbe.class });
    }
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, handlers);
    List<StressNode__c> parents = manyParents ? [SELECT Id FROM StressNode__c WHERE Status__c = 'A3MANY' ORDER BY Name] : [SELECT Id FROM StressNode__c WHERE Status__c = 'A3ONE'];
    List<StressNode__c> rows = new List<StressNode__c>();
    for (Integer i = 0; i < 200; i++) {
        rows.add(new StressNode__c(Name = 'a3-' + i, Parent__c = parents[manyParents ? i : 0].Id));
    }
    StressHeapProbe.reset();
    StressProbe.maxHeapAtRunStart = 0;
    Savepoint sp = Database.setSavepoint();
    Integer heap0 = Limits.getHeapSize();
    Map<String, Object> before = StressProbe.limitsNow();
    insert rows;
    Map<String, Object> delta = StressProbe.diff(before, StressProbe.limitsNow());
    Integer retained = Limits.getHeapSize() - heap0;
    Set<String> notes = new Set<String>();
    for (StressNode__c parent : [SELECT Note__c FROM StressNode__c WHERE Id IN :parents]) {
        notes.add(parent.Note__c);
    }
    Database.rollback(sp);
    return new Map<String, Object>{
        'cpu' => delta.get('cpu'), 'dml' => delta.get('dml'), 'dmlRows' => delta.get('dmlRows'), 'parentNotes' => notes, 'retainedHeapDelta' => retained,
        'peakHeapDelta' => (probe ? StressHeapProbe.peakHeap - heap0 : null), 'maxHeapAtRunStartDelta' => StressProbe.maxHeapAtRunStart - heap0
    };
}

measure('UPDATE_PARENT', 1, manyParents, false);
for (Integer n : ns) {
    Map<String, Object> row = new Map<String, Object>();
    row.put('update', measure('UPDATE_PARENT', n, manyParents, withProbe));
    StressProbe.note('N=' + n + ' manyParents=' + manyParents + ' UPDATE_PARENT ' + JSON.serialize(row.get('update')) + ' cpuNow=' + Limits.getCpuTime());
    if (measureNoop) {
        row.put('noop', measure('NOOP', n, manyParents, false));
        StressProbe.note('N=' + n + ' manyParents=' + manyParents + ' NOOP ' + JSON.serialize(row.get('noop')) + ' cpuNow=' + Limits.getCpuTime());
    }
    r.put('N=' + n, row);
}
StressRegistry.clear();
StressProbe.emit('a3-many-small', r);
