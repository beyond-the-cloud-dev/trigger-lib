Map<String, Object> r = new Map<String, Object>();
Integer size = 10000;
String variant = 'ONE_NOOP_EACH';
StressProbe.sampleHeapAtRunStart = false;
if (variant == 'PLAIN') {
    StressPlain.active = true;
} else if (variant == 'ONE_NOOP_EACH') {
    StressConfig.writerMode = 'NOOP';
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_UPDATE, new List<Object>{ StressVals.V001.class });
    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_UPDATE, new List<Object>{ StressWrites.W001.class });
}
List<StressNode__c> rows = new List<StressNode__c>();
for (StressNode__c row : [SELECT Id FROM StressNode__c WHERE Status__c = 'BULK' ORDER BY Level__c, Name LIMIT :size]) {
    rows.add(new StressNode__c(Id = row.Id, Value__c = 9));
}
Savepoint sp = Database.setSavepoint();
Integer runs0 = StressProbe.runs;
Map<String, Object> before = StressProbe.limitsNow();
update rows;
Map<String, Object> delta = StressProbe.diff(before, StressProbe.limitsNow());
Database.rollback(sp);
r.put('variant', variant);
r.put('size', size);
r.put('delta', delta);
r.put('libraryRuns', StressProbe.runs - runs0);
StressProbe.emit('a8-fixed-' + variant + '-' + size, r);
