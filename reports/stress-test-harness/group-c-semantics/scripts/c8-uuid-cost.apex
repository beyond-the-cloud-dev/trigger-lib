Map<String, Object> r = new Map<String, Object>();
Integer t0 = Limits.getCpuTime();
for (Integer i = 0; i < 2000; i++) {
    String u = UUID.randomUUID().toString();
}
r.put('UUID.randomUUID().toString() x2000 ms', Limits.getCpuTime() - t0);
t0 = Limits.getCpuTime();
for (Integer i = 0; i < 2000; i++) {
    StressNode__c n = new StressNode__c(Id = null, Note__c = 'n' + i);
}
r.put('new SObject x2000 ms (loop baseline)', Limits.getCpuTime() - t0);
StressProbe.emit('c8-uuid-cost', r);
