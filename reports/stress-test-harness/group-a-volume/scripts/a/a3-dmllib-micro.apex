Map<String, Object> r = new Map<String, Object>();
Integer iterations = 2000;
List<StressNode__c> parents = [SELECT Id FROM StressNode__c WHERE Status__c = 'BULK' AND Level__c < 10];
Id oneId = parents[0].Id;
Object sink;
Integer c0;

DML.Committable freshUnit() {
    return new DML().combineOnDuplicate().systemMode().withoutSharing().identifier('microUow');
}

for (Integer pass = 0; pass < 2; pass++) {
    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
        sink = new StressNode__c(Id = oneId, Note__c = 'W001');
    }
    r.put(pass + ' a construct SObject only', Limits.getCpuTime() - c0);

    DML.Committable unit = freshUnit();
    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
        unit.toUpdate(new StressNode__c(Id = oneId, Note__c = 'W001'));
    }
    r.put(pass + ' b toUpdate SAME Id (1 add + merges)', Limits.getCpuTime() - c0);

    unit = freshUnit();
    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
        unit.toUpdate(new StressNode__c(Id = parents[i].Id, Note__c = 'W001'));
    }
    r.put(pass + ' c toUpdate DISTINCT Ids (no merge)', Limits.getCpuTime() - c0);

    TriggerOrchestrator.UnitOfWork wrapped = new TriggerOrchestrator.UnitOfWork();
    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
        wrapped.toUpdate(new StressNode__c(Id = oneId, Note__c = 'W001'));
    }
    r.put(pass + ' d TriggerOrchestrator.UnitOfWork toUpdate SAME Id', Limits.getCpuTime() - c0);

    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
        sink = StressNode__c.SObjectType.getDescribe().fields.getMap();
    }
    r.put(pass + ' e getDescribe().fields.getMap()', Limits.getCpuTime() - c0);

    StressNode__c sample = new StressNode__c(Id = oneId, Note__c = 'W001');
    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
        sink = sample.getPopulatedFieldsAsMap();
    }
    r.put(pass + ' f getPopulatedFieldsAsMap()', Limits.getCpuTime() - c0);

    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
        sink = UUID.randomUUID().toString();
    }
    r.put(pass + ' g UUID.randomUUID().toString()', Limits.getCpuTime() - c0);

    Map<Id, StressNode__c> handMerge = new Map<Id, StressNode__c>();
    c0 = Limits.getCpuTime();
    for (Integer i = 0; i < iterations; i++) {
        StressNode__c incoming = new StressNode__c(Id = oneId, Note__c = 'W001');
        StressNode__c existing = handMerge.get(incoming.Id);
        if (existing == null) {
            handMerge.put(incoming.Id, incoming);
        } else {
            existing.Note__c = incoming.Note__c;
        }
    }
    r.put(pass + ' h hand-written Map<Id,SObject> merge', Limits.getCpuTime() - c0);

}
r.put('iterations', iterations);
StressProbe.emit('a3-dmllib-micro', r);
