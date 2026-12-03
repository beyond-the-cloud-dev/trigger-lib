Map<String, Object> r = new Map<String, Object>();
for (String c : new List<String>{ 'LIBRARY_archive_writer_listed_first', 'PLAIN_APEX_same_steps_in_order' }) {
    Savepoint sp = Database.setSavepoint();
    Map<String, Object> out = new Map<String, Object>();
    try {
        StressRegistry.clear();
        StressNode__c current = new StressNode__c(Name = 'current summary', Key__c = 'CURRENT', Status__c = 'SUMMARY');
        insert current;
        StressConfig.knobs.put('currentSummaryId', current.Id);
        if (c.startsWith('LIBRARY')) {
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressKeyArchiveWriter.class, StressKeyCurrentWriter.class });
            try {
                insert new StressNode__c(Name = 'new period', Status__c = 'ROTATE');
                out.put('result', 'SAVED');
            } catch (DmlException e) {
                out.put('result', e.getMessage().left(330).replace('\n', ' '));
            }
        } else {
            StressNode__c periodRow = new StressNode__c(Name = 'new period', Status__c = 'ROTATE');
            insert periodRow;
            update new StressNode__c(Id = current.Id, Key__c = 'ARCHIVED-' + periodRow.Id, Status__c = 'ARCHIVED');
            insert new StressNode__c(Name = 'current summary', Key__c = 'CURRENT', Status__c = 'SUMMARY');
            out.put('result', 'SAVED');
        }
        out.put('rows with Key__c CURRENT', [SELECT COUNT() FROM StressNode__c WHERE Key__c = 'CURRENT']);
        out.put('archived rows', [SELECT COUNT() FROM StressNode__c WHERE Status__c = 'ARCHIVED']);
    } catch (Exception e) {
        out.put('exception', e.getTypeName() + ': ' + e.getMessage().left(300));
    }
    Database.rollback(sp);
    r.put(c, out);
}
StressRegistry.clear();
StressProbe.emit('c8-key-rotation', r);
