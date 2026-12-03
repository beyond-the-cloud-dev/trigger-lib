Map<String, Object> r = new Map<String, Object>();
StressProbe.sampleHeapAtRunStart = false;
List<String> labels = new List<String>{ 'empty', 'rows1000', 'rows10000', 'accountFieldMap' };
List<StressFatPopulator> handlers = new List<StressFatPopulator>{
    new StressFatPopulator(0, false), new StressFatPopulator(1000, false), new StressFatPopulator(10000, false), new StressFatPopulator(0, true)
};
for (Integer i = 0; i < handlers.size(); i++) {
    StressFatPopulator handler = handlers[i];
    Integer c0 = Limits.getCpuTime();
    String text = String.valueOf(handler);
    Integer directCpu = Limits.getCpuTime() - c0;
    String name = text.substringBefore(':');

    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, new List<Object>{ handler });
    List<StressNode__c> rows = new List<StressNode__c>{ new StressNode__c(Name = 'a8-ts') };
    Savepoint sp = Database.setSavepoint();
    c0 = Limits.getCpuTime();
    insert rows;
    Integer insertCpu = Limits.getCpuTime() - c0;
    Database.rollback(sp);

    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, new List<Object>());
    rows = new List<StressNode__c>{ new StressNode__c(Name = 'a8-ts') };
    sp = Database.setSavepoint();
    c0 = Limits.getCpuTime();
    insert rows;
    Integer baselineCpu = Limits.getCpuTime() - c0;
    Database.rollback(sp);

    Map<String, Object> row = new Map<String, Object>{ 'toStringLength' => text.length(), 'toStringCpuMs' => directCpu, 'derivedName' => name, 'insert1RowCpu' => insertCpu, 'insert1RowNoHandlerCpu' => baselineCpu };
    r.put(labels[i], row);
    StressProbe.note(labels[i] + ' ' + JSON.serialize(row));
}
StressRegistry.clear();
StressProbe.emit('a8-tostring', r);
