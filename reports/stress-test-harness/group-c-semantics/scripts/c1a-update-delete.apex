Map<String, Object> r = new Map<String, Object>();
List<String> modes = new List<String>{ 'RECORD_DIFF', 'RECORD_SAME', 'FIELD_DIFF', 'FIELD_SAME', 'FIELD_SPREAD', 'MIXED' };
List<Integer> counts = new List<Integer>{ 1, 2 };
for (String ctx : new List<String>{ 'BEFORE_UPDATE', 'BEFORE_DELETE' }) {
    for (String mode : modes) {
        for (Integer n : counts) {
            Savepoint sp = Database.setSavepoint();
            String outcome;
            try {
                StressRegistry.clear();
                StressConfig.validatorMode = mode;
                StressNode__c node = new StressNode__c(Name = 'n', Status__c = ctx == 'BEFORE_DELETE' ? 'UNDELETABLE' : 'OK');
                insert node;
                if (ctx == 'BEFORE_UPDATE') {
                    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_UPDATE, StressRegistry.family('StressVals', 'V', n));
                    update new StressNode__c(Id = node.Id, Status__c = 'INVALID');
                } else {
                    StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_DELETE, StressRegistry.family('StressVals', 'V', n));
                    delete node;
                }
                outcome = 'SAVED';
            } catch (DmlException e) {
                outcome = e.getDmlType(0) + ' | ' + e.getDmlMessage(0).left(220) + ' | fields=' + e.getDmlFieldNames(0);
            } catch (Exception e) {
                outcome = e.getTypeName() + ': ' + e.getMessage().left(220);
            }
            Database.rollback(sp);
            r.put(ctx + ' ' + mode + ' x' + n, outcome);
        }
    }
}
StressRegistry.clear();
StressProbe.emit('c1a-update-delete', r);
