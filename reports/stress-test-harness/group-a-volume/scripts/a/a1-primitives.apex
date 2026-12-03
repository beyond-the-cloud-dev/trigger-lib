Map<String, Object> r = new Map<String, Object>();
Integer iterations = 20000;
StressNode__c row = new StressNode__c(Name = 'x', Counter__c = 1, Value__c = 1);
TriggerTypes.TriggerRecord tr = new TriggerTypes.TriggerRecord(row, null);
Object sink;
Integer c0;

Object emptyMethod(Object value) {
    return value;
}

for (Integer pass = 0; pass < 2; pass++) {
    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
    }
    r.put(pass + ' 01 empty loop', Limits.getCpuTime() - c0);

    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
        sink = emptyMethod(i);
    }
    r.put(pass + ' 02 local method call', Limits.getCpuTime() - c0);

    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
        sink = row.Name;
    }
    r.put(pass + ' 03 static field read', Limits.getCpuTime() - c0);

    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
        sink = row.get(StressNode__c.Name);
    }
    r.put(pass + ' 04 dynamic get(SObjectField)', Limits.getCpuTime() - c0);

    SObjectField nameField = StressNode__c.Name;
    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
        sink = row.get(nameField);
    }
    r.put(pass + ' 05 dynamic get(cached token var)', Limits.getCpuTime() - c0);

    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
        row.Counter__c = 2;
    }
    r.put(pass + ' 06 static field write', Limits.getCpuTime() - c0);

    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
        row.put(StressNode__c.Counter__c, 2);
    }
    r.put(pass + ' 07 dynamic put(SObjectField)', Limits.getCpuTime() - c0);

    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
        sink = tr.get(StressNode__c.Name);
    }
    r.put(pass + ' 08 TriggerRecord.get', Limits.getCpuTime() - c0);

    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
        sink = tr.isNotNull(StressNode__c.Name);
    }
    r.put(pass + ' 09 TriggerRecord.isNotNull', Limits.getCpuTime() - c0);

    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
        tr.put(StressNode__c.Counter__c, 2);
    }
    r.put(pass + ' 10 TriggerRecord.put', Limits.getCpuTime() - c0);

    Decimal d = 1;
    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
        d = (d ?? 0) + 1;
    }
    r.put(pass + ' 11 Decimal null-coalesce add', Limits.getCpuTime() - c0);


    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
        sink = UUID.randomUUID().toString();
    }
    r.put(pass + ' 13 UUID.randomUUID().toString()', Limits.getCpuTime() - c0);
}
r.put('iterations', iterations);
StressProbe.emit('a1-primitives', r);
