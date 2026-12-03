Map<String, Object> r = new Map<String, Object>();
List<StressNode__c> ballast = new List<StressNode__c>();
Integer c0;
for (Integer size : new List<Integer>{ 0, 2000, 10000, 20000 }) {
    while (ballast.size() < size) {
        ballast.add(new StressNode__c(Name = 'ballast-' + ballast.size(), Value__c = 1));
    }
    c0 = Limits.getCpuTime();
    Integer h;
    for (Integer i = 0; i < 2000; i++) {
        h = Limits.getHeapSize();
    }
    r.put('ballast=' + size + ' heap=' + h + ' 2000x getHeapSize ms', Limits.getCpuTime() - c0);
}
StressProbe.emit('a6-heapsize-cost', r);
