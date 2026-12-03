Map<String, Object> r = new Map<String, Object>();
List<String> cases = new List<String>{ 'A_200_rows_same_key', 'B_two_writers_same_key_1_row', 'C_200_rows_unique_keys', 'D1_update_writer_first_then_upsert_writer', 'D2_upsert_writer_first_then_update_writer', 'E_summary_per_parent_5x40' };
for (String c : cases) {
    Savepoint sp = Database.setSavepoint();
    Integer logBefore = StressLogger.logCalls;
    StressProbe.runsByKey.clear();
    StressProbe.events.clear();
    Map<String, Object> out = new Map<String, Object>();
    try {
        StressRegistry.clear();
        StressConfig.knobs.clear();
        List<StressNode__c> rows = new List<StressNode__c>();
        StressNode__c target;
        List<StressNode__c> parents = new List<StressNode__c>();
        if (c.startsWith('A')) {
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressUpsertWriter.class });
            for (Integer i = 0; i < 200; i++) {
                rows.add(new StressNode__c(Name = 'r' + i, Status__c = 'UPSERT'));
            }
        } else if (c.startsWith('B')) {
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressUpsertWriter.class, StressUpsertWriterB.class });
            rows.add(new StressNode__c(Name = 'r0', Status__c = 'UPSERT'));
        } else if (c.startsWith('C')) {
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressUniqueUpsertWriter.class });
            for (Integer i = 0; i < 200; i++) {
                rows.add(new StressNode__c(Name = 'r' + i, Status__c = 'UPSERT_UNIQUE'));
            }
        } else if (c.startsWith('D')) {
            target = new StressNode__c(Name = 'target', Key__c = 'T-1', Note__c = 'original', Value__c = 1);
            insert target;
            StressProbe.runsByKey.clear();
            StressConfig.knobs.put('upsertKey', 'T-1');
            StressConfig.knobs.put('targetId', target.Id);
            List<Object> order = c.startsWith('D1') ? new List<Object>{ StressTargetUpdateWriter.class, StressUpsertWriter.class } : new List<Object>{ StressUpsertWriter.class, StressTargetUpdateWriter.class };
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, order);
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_UPDATE, new List<Object>{ StressCountingHandler.class });
            rows.add(new StressNode__c(Name = 'r0', Status__c = 'UPSERT'));
        } else {
            for (Integer p = 0; p < 5; p++) {
                parents.add(new StressNode__c(Name = 'parent' + p));
            }
            insert parents;
            StressProbe.runsByKey.clear();
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressSummaryUpsertWriter.class });
            for (Integer i = 0; i < 200; i++) {
                rows.add(new StressNode__c(Name = 'child' + i, Status__c = 'SUMUP', Parent__c = parents[Math.mod(i, 5)].Id));
            }
        }
        Map<String, Object> before = StressProbe.limitsNow();
        try {
            insert rows;
            out.put('result', 'SAVED');
        } catch (DmlException e) {
            out.put('result', 'DmlException: ' + e.getMessage().left(400).replace('\n', ' '));
        }
        out.put('delta', StressProbe.diff(before, StressProbe.limitsNow()));
        out.put('runs', StressProbe.runsByKey.clone());
        out.put('summaryRows', [SELECT COUNT() FROM StressNode__c WHERE Status__c = 'SUMMARY']);
        if (target != null) {
            out.put('target after', [SELECT Name, Note__c, Value__c, Status__c FROM StressNode__c WHERE Id = :target.Id]);
            out.put('beforeUpdateRowsCounted', StressProbe.get('count.StressNode__c.BEFORE_UPDATE'));
            StressProbe.counters.clear();
        }
        out.put('logCalls', StressLogger.logCalls - logBefore);
    } catch (Exception e) {
        out.put('exception', e.getTypeName() + ': ' + e.getMessage().left(300));
    }
    Database.rollback(sp);
    r.put(c, out);
}
StressRegistry.clear();
StressProbe.emit('c2-upserts', r);
