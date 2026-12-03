Map<String, Object> r = new Map<String, Object>();
StressConfig.validatorMode = 'RECORD_DIFF';
StressConfig.knobs.put('enqueue', true);
StressConfig.knobs.put('publishImmediate', true);
StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, new List<Object>{ StressVals.V001.class });
StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressEnqueueDispatcher.class });
List<StressNode__c> rows = new List<StressNode__c>();
for (Integer i = 0; i < 150; i++) {
    rows.add(new StressNode__c(Name = 'C5B-' + i, Status__c = i == 17 ? 'INVALID' : 'DISPATCH'));
}
try {
    insert rows;
    r.put('result', 'SAVED');
} catch (DmlException e) {
    r.put('result', 'DmlException ' + e.getDmlType(0));
}
r.put('Limits.getQueueableJobs()', Limits.getQueueableJobs());
r.put('Limits.getPublishImmediateDML()', Limits.getPublishImmediateDML());
insert new StressMaster__c(Name = 'C5B transaction committed marker');
StressRegistry.clear();
StressProbe.emit('c5b-all-or-none-commit', r);
