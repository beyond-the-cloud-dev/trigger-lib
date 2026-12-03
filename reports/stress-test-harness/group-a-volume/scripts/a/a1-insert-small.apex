Map<String, Object> r = new Map<String, Object>();
List<Integer> ns = new List<Integer>{ 0, 10, 50 };
Integer reps = 3;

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

List<StressNode__c> freshRows() {
    List<StressNode__c> rows = new List<StressNode__c>();
    for (Integer i = 0; i < 200; i++) {
        rows.add(new StressNode__c(Name = 'a1-' + i));
    }
    return rows;
}

Map<String, Object> measure(Boolean plain, Integer n, Boolean probe) {
    StressRegistry.clear();
    StressPlain.active = plain;
    StressPlain.populators = n;
    if (!plain) {
        List<Object> handlers = handlersFor('StressPops', 'P', n);
        if (probe) {
            handlers.add(StressHeapProbe.class);
        }
        StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, handlers);
    }
    List<StressNode__c> rows = freshRows();
    StressHeapProbe.reset();
    Savepoint sp = Database.setSavepoint();
    Integer heap0 = Limits.getHeapSize();
    Integer cpu0 = Limits.getCpuTime();
    insert rows;
    Integer cpu = Limits.getCpuTime() - cpu0;
    Integer wrong = 0;
    for (StressNode__c row : [SELECT Counter__c FROM StressNode__c WHERE Id IN :rows]) {
        if ((row.Counter__c ?? 0) != n) {
            wrong++;
        }
    }
    Database.rollback(sp);
    StressPlain.active = false;
    return new Map<String, Object>{ 'cpu' => cpu, 'wrongCounters' => wrong, 'peakHeapDelta' => (probe ? StressHeapProbe.peakHeap - heap0 : null) };
}

Integer median(List<Integer> values) {
    List<Integer> sorted = values.clone();
    sorted.sort();
    return sorted[sorted.size() / 2];
}

measure(false, 1, false);
measure(true, 1, false);
for (Integer n : ns) {
    List<Integer> libCpu = new List<Integer>();
    List<Integer> plainCpu = new List<Integer>();
    Integer wrongLib = 0;
    Integer wrongPlain = 0;
    Map<String, Object> probeRun = measure(false, n, true);
    for (Integer rep = 0; rep < reps; rep++) {
        Map<String, Object> lib = measure(false, n, false);
        Map<String, Object> pl = measure(true, n, false);
        libCpu.add((Integer) lib.get('cpu'));
        plainCpu.add((Integer) pl.get('cpu'));
        wrongLib += (Integer) lib.get('wrongCounters');
        wrongPlain += (Integer) pl.get('wrongCounters');
    }
    Map<String, Object> row = new Map<String, Object>{
        'libCpu' => libCpu, 'plainCpu' => plainCpu, 'libMedian' => median(libCpu), 'plainMedian' => median(plainCpu),
        'wrongLib' => wrongLib, 'wrongPlain' => wrongPlain, 'peakHeapDeltaWithProbe' => probeRun.get('peakHeapDelta'), 'probeRunCpu' => probeRun.get('cpu')
    };
    r.put('N=' + n, row);
    StressProbe.note('N=' + n + ' ' + JSON.serialize(row) + ' cpuNow=' + Limits.getCpuTime());
}
StressRegistry.clear();
StressProbe.emit('a1-insert-small', r);
