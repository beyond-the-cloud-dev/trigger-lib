Map<String, Object> r = new Map<String, Object>();
List<String> cases = new List<String>{ 'K1_shared_then_own_note', 'K2_own_then_shared_note', 'L1_stale_writer_then_dispatcher_direct_dml', 'L2_dispatcher_direct_dml_then_stale_writer', 'L3_stale_writer_then_own_unit_writer_nested', 'L4_own_unit_writer_nested_then_stale_writer', 'M_two_rollup_writers_same_parent_field' };
for (String c : cases) {
    Savepoint sp = Database.setSavepoint();
    StressProbe.events.clear();
    StressProbe.runsByKey.clear();
    Map<String, Object> out = new Map<String, Object>();
    try {
        StressRegistry.clear();
        StressNode__c parent = new StressNode__c(Name = 'parent', Counter__c = 5, Note__c = 'original');
        insert parent;
        if (c.startsWith('M')) {
            parent.Counter__c = 0;
            update parent;
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressCountRollupWriter.class, StressCountRollupWriterB.class });
            List<StressNode__c> kids = new List<StressNode__c>();
            for (Integer i = 0; i < 200; i++) {
                kids.add(new StressNode__c(Name = 'k' + i, Parent__c = parent.Id, Status__c = Math.mod(i, 2) == 0 ? 'INCR' : 'INCR2'));
            }
            insert kids;
            out.put('expected Counter__c', 200);
        } else {
            StressNode__c child = new StressNode__c(Name = 'child', Parent__c = parent.Id, Value__c = 1, Status__c = 'LOSTUPD');
            insert child;
            List<Object> handlers;
            if (c.startsWith('K1')) {
                handlers = new List<Object>{ StressSharedNoteWriter.class, StressOwnNoteWriter.class };
            } else if (c.startsWith('K2')) {
                handlers = new List<Object>{ StressOwnNoteWriter.class, StressSharedNoteWriter.class };
            } else if (c.startsWith('L1')) {
                handlers = new List<Object>{ StressStaleCounterWriter.class, StressFreshBumpDispatcher.class };
            } else if (c.startsWith('L2')) {
                handlers = new List<Object>{ StressFreshBumpDispatcher.class, StressStaleCounterWriter.class };
            } else if (c.startsWith('L3')) {
                handlers = new List<Object>{ StressStaleCounterWriter.class, StressOwnBumpWriter.class };
            } else {
                handlers = new List<Object>{ StressOwnBumpWriter.class, StressStaleCounterWriter.class };
            }
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_UPDATE, handlers);
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressBumpParentWriter.class });
            StressProbe.runsByKey.clear();
            update new StressNode__c(Id = child.Id, Value__c = 2);
            out.put('expected Counter__c', c.startsWith('K') ? 5 : 106);
        }
        StressNode__c after = [SELECT Counter__c, Note__c FROM StressNode__c WHERE Id = :parent.Id];
        out.put('actual Counter__c', after.Counter__c);
        out.put('actual Note__c', after.Note__c);
        out.put('trace', new List<String>(StressProbe.events));
        out.put('runs', StressProbe.runsByKey.clone());
    } catch (Exception e) {
        out.put('exception', e.getTypeName() + ': ' + e.getMessage().left(400));
    }
    Database.rollback(sp);
    r.put(c, out);
}
StressRegistry.clear();
StressProbe.emit('c3-lost-update', r);
