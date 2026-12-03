Map<String, Object> r = new Map<String, Object>();
for (String c : new List<String>{ 'ALL_OR_NONE_1_row', 'PARTIAL_200_rows' }) {
    Savepoint sp = Database.setSavepoint();
    Integer logBefore = StressLogger.logCalls;
    Map<String, Object> out = new Map<String, Object>();
    try {
        StressRegistry.clear();
        StressConfig.writerMode = 'UPDATE_PARENT';
        insert new StressNode__c(Name = 'holder of the key', Key__c = 'TAKEN-1');
        StressNode__c parent = new StressNode__c(Name = 'parent');
        insert parent;
        StressConfig.knobs.put('dupKey', 'TAKEN-1');
        List<Object> writers = StressRegistry.family('StressWrites', 'W', 49);
        writers.add(36, StressDupKeyWriter.class);
        StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, writers);
        out.put('writers registered', writers.size());
        List<StressNode__c> rows = new List<StressNode__c>();
        Integer size = c.startsWith('PARTIAL') ? 200 : 1;
        for (Integer i = 0; i < size; i++) {
            rows.add(new StressNode__c(Name = 'child' + i, Status__c = 'DUPKEY', Parent__c = parent.Id));
        }
        if (c.startsWith('PARTIAL')) {
            List<Database.SaveResult> results = Database.insert(rows, false);
            Integer ok = 0;
            Set<String> messages = new Set<String>();
            for (Database.SaveResult sr : results) {
                if (sr.isSuccess()) {
                    ok++;
                } else {
                    messages.add(sr.getErrors()[0].getStatusCode() + ': ' + sr.getErrors()[0].getMessage().left(600));
                }
            }
            out.put('saved', ok);
            out.put('failed', results.size() - ok);
            out.put('distinct messages', messages);
        } else {
            try {
                insert rows;
                out.put('result', 'SAVED');
            } catch (DmlException e) {
                out.put('exception type', e.getTypeName());
                out.put('getMessage()', e.getMessage());
                out.put('getDmlType(0)', String.valueOf(e.getDmlType(0)));
                out.put('getDmlFieldNames(0)', e.getDmlFieldNames(0));
                out.put('mentions a handler name (W0xx or StressDupKeyWriter)', Pattern.matches('(?s).*(W0\\d\\d|StressDupKeyWriter).*', e.getMessage()));
            }
        }
        out.put('logger entries', StressLogger.logCalls - logBefore);
    } catch (Exception e) {
        out.put('exception', e.getTypeName() + ': ' + e.getMessage().left(400));
    }
    Database.rollback(sp);
    r.put(c, out);
}
StressRegistry.clear();
StressProbe.emit('c7-attribution', r);
