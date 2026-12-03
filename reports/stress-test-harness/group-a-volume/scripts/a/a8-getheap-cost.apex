Map<String, Object> r = new Map<String, Object>();
List<StressNode__c> ballast = new List<StressNode__c>();
Integer c0;
for (Integer size : new List<Integer>{ 0, 1000, 10000 }) {
    while (ballast.size() < size) {
        ballast.add(new StressNode__c(Value__c = 9));
    }
    c0 = Limits.getCpuTime();
    Integer h;
    for (Integer i = 0; i < 20; i++) {
        h = Limits.getHeapSize();
    }
    r.put('objects=' + size + ' heap=' + h + ' ms per getHeapSize', (Limits.getCpuTime() - c0) / 20.0);
    StressProbe.note('objects=' + size + ' heap=' + h + ' ms per call=' + ((Limits.getCpuTime() - c0) / 20.0));
}
StressProbe.emit('a8-getheap-cost', r);
