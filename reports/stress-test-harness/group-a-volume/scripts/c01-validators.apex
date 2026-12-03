Map<String, Object> r = new Map<String, Object>();
List<String> modes = new List<String>{ 'RECORD_DIFF', 'RECORD_SAME', 'FIELD_DIFF', 'FIELD_SAME', 'FIELD_SPREAD', 'MIXED' };
List<Integer> counts = new List<Integer>{ 1, 2, 3 };
for (String mode : modes) {
    for (Integer n : counts) {
        Savepoint sp = Database.setSavepoint();
        String outcome;
        try {
            StressConfig.validatorMode = mode;
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, StressRegistry.family('StressVals', 'V', n));
            insert new StressNode__c(Name = 'bad', Status__c = 'INVALID');
            outcome = 'SAVED';
        } catch (DmlException e) {
            outcome = e.getDmlType(0) + ' | ' + e.getDmlMessage(0) + ' | fields=' + e.getDmlFieldNames(0) + ' | numErrorsOnRow=' + e.getNumDml();
        } catch (Exception e) {
            outcome = e.getTypeName() + ': ' + e.getMessage();
        }
        Database.rollback(sp);
        r.put(mode + ' x' + n, outcome);
    }
}
StressRegistry.clear();
Savepoint sp2 = Database.setSavepoint();
StressConfig.validatorMode = 'RECORD_DIFF';
StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, StressRegistry.family('StressVals', 'V', 2));
List<StressNode__c> rows = new List<StressNode__c>{ new StressNode__c(Name = 'good'), new StressNode__c(Name = 'bad', Status__c = 'INVALID') };
List<Database.SaveResult> results = Database.insert(rows, false);
List<String> partial = new List<String>();
for (Database.SaveResult sr : results) {
    partial.add(sr.isSuccess() ? 'OK' : String.valueOf(sr.getErrors()[0].getStatusCode()) + ': ' + sr.getErrors()[0].getMessage());
}
r.put('partial RECORD_DIFF x2 (1 good, 1 bad)', partial);
Database.rollback(sp2);
StressProbe.emit('c01-validators', r);
