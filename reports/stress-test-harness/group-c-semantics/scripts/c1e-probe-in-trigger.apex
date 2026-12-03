Map<String, Object> r = new Map<String, Object>();
List<List<String>> cases = new List<List<String>>{
    new List<String>{ 'R:first record error', 'R:second record error' },
    new List<String>{ 'F:Note__c:first note error', 'F:Note__c:second note error' },
    new List<String>{ 'R:A', 'F:Note__c:X', 'F:Status__c:Y', 'R:B', 'F:Note__c:Z' }
};
Integer i = 0;
for (List<String> probe : cases) {
    i++;
    Savepoint sp = Database.setSavepoint();
    try {
        StressConfig.knobs.put('probeErrors', probe);
        StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, new List<Object>{ StressErrorProbeValidator.class });
        StressProbe.events.clear();
        Database.SaveResult sr = Database.insert(new StressNode__c(Name = 'probe', Status__c = 'PROBE'), false);
        List<String> errs = new List<String>();
        for (Database.Error e : sr.getErrors()) {
            errs.add(e.getStatusCode() + '|' + e.getFields() + '|' + e.getMessage());
        }
        r.put('case' + i + ' ' + String.join(probe, ', '), new Map<String, Object>{ 'insideTrigger' => new List<String>(StressProbe.events), 'saveResultErrors' => errs });
    } catch (Exception e) {
        r.put('case' + i + ' exception', e.getTypeName() + ': ' + e.getMessage());
    }
    Database.rollback(sp);
}
StressRegistry.clear();
StressProbe.events.clear();
Savepoint sp2 = Database.setSavepoint();
StressPlain.active = true;
StressPlain.validators = 2;
Database.SaveResult plain = Database.insert(new StressNode__c(Name = 'plain', Status__c = 'INVALID'), false);
List<String> plainErrs = new List<String>();
for (Database.Error e : plain.getErrors()) {
    plainErrs.add(e.getStatusCode() + '|' + e.getFields() + '|' + e.getMessage());
}
r.put('hand-written trigger, 2 record-level addError', plainErrs);
StressPlain.active = false;
Database.rollback(sp2);
StressProbe.emit('c1e-probe-in-trigger', r);
