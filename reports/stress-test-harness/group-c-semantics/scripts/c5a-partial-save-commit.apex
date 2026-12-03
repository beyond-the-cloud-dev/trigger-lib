Map<String, Object> r = new Map<String, Object>();
r.put('startedAt', Datetime.now().formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\''));
r.put('jobsBefore', [SELECT COUNT() FROM AsyncApexJob WHERE ApexClass.Name = 'StressNoopJob']);
r.put('eventMastersBefore', [SELECT COUNT() FROM StressMaster__c WHERE Name LIKE 'event dispatch of%']);
StressConfig.validatorMode = 'RECORD_DIFF';
StressConfig.knobs.put('enqueue', true);
StressConfig.knobs.put('publishImmediate', true);
StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, new List<Object>{ StressVals.V001.class });
StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressEnqueueDispatcher.class });
List<StressNode__c> rows = new List<StressNode__c>();
for (Integer i = 0; i < 200; i++) {
    rows.add(new StressNode__c(Name = 'C5A-' + i, Status__c = i == 17 ? 'INVALID' : 'DISPATCH'));
}
Map<String, Object> before = StressProbe.limitsNow();
List<Database.SaveResult> results = Database.insert(rows, false);
r.put('delta', StressProbe.diff(before, StressProbe.limitsNow()));
Integer ok = 0;
for (Database.SaveResult sr : results) {
    ok += sr.isSuccess() ? 1 : 0;
}
r.put('saved', ok);
r.put('Limits.getQueueableJobs()', Limits.getQueueableJobs());
r.put('Limits.getPublishImmediateDML()', Limits.getPublishImmediateDML());
StressRegistry.clear();
StressProbe.emit('c5a-partial-save-commit', r);
