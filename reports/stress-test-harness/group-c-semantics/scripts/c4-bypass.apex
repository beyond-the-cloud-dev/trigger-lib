Map<String, Object> r = new Map<String, Object>();
List<String> cases = new List<String>{ 'A0_control_caller_bypass_around_dml', 'A_bypass_inside_writer_action', 'B_reentrant_service_clears_caller_bypass', 'C_all_plus_clearFor_node', 'D1_nested_bypass_NEVER_CLEARED', 'D2_nested_bypass_FINALLY', 'D3_nested_bypass_FINALIZER' };
for (String c : cases) {
    Savepoint sp = Database.setSavepoint();
    StressProbe.counters.clear();
    StressProbe.runsByKey.clear();
    TriggerOrchestrator.bypass().clear();
    StressConfig.knobs.clear();
    Map<String, Object> out = new Map<String, Object>();
    try {
        StressRegistry.clear();
        StressRegistry.register(StressMaster__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, new List<Object>{ StressCountingHandler.class });
        if (c.startsWith('A0')) {
            TriggerOrchestrator.bypass().sObject(StressMaster__c.SObjectType);
            try {
                insert new StressMaster__c(Name = 'caller bypassed');
            } finally {
                TriggerOrchestrator.bypass().clearFor(StressMaster__c.SObjectType);
            }
            out.put('expected master BEFORE_INSERT handler rows', 0);
        } else if (c.startsWith('A')) {
            StressNode__c parent = new StressNode__c(Name = 'p');
            insert parent;
            StressNode__c child = new StressNode__c(Name = 'c', Parent__c = parent.Id, Value__c = 1);
            insert child;
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_UPDATE, new List<Object>{ StressBypassingWriter.class });
            update new StressNode__c(Id = child.Id, Value__c = 2);
            out.put('expected master BEFORE_INSERT handler rows', 0);
            out.put('masters written', [SELECT COUNT() FROM StressMaster__c WHERE Name = 'written while bypassed']);
        } else if (c.startsWith('B')) {
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, new List<Object>{ StressCountingHandler.class });
            TriggerOrchestrator.bypass().sObject(StressNode__c.SObjectType);
            insert new StressNode__c(Name = 'first save, caller bypass on');
            TriggerOrchestrator.bypass().sObject(StressNode__c.SObjectType);
            try {
                insert new StressNode__c(Name = 'service save');
            } finally {
                TriggerOrchestrator.bypass().clearFor(StressNode__c.SObjectType);
            }
            insert new StressNode__c(Name = 'second save, caller still expects bypass');
            out.put('expected node BEFORE_INSERT handler rows', 0);
        } else if (c.startsWith('C')) {
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, new List<Object>{ StressCountingHandler.class });
            TriggerOrchestrator.bypass().all();
            TriggerOrchestrator.bypass().clearFor(StressNode__c.SObjectType);
            insert new StressNode__c(Name = 'after all + clearFor(node)');
            out.put('node BEFORE_INSERT handler rows (0 = still bypassed)', StressProbe.get('count.StressNode__c.BEFORE_INSERT'));
        } else {
            StressConfig.knobs.put('nestedBypassStyle', c.substringAfter('nested_bypass_'));
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, new List<Object>{ StressCountingHandler.class });
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressMasterPerChunkWriter.class, StressCountingHandler.class });
            StressRegistry.register(StressMaster__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressNestedBypassWriter.class });
            List<StressNode__c> rows = new List<StressNode__c>();
            for (Integer i = 0; i < 400; i++) {
                rows.add(new StressNode__c(Name = 'n' + i, Status__c = 'LEAK'));
            }
            insert rows;
            Integer afterOuter = StressProbe.get('count.StressNode__c.BEFORE_INSERT');
            insert new StressNode__c(Name = 'later statement');
            out.put('node BEFORE_INSERT rows counted during the 400-row insert (expected 400 + 1 per master node if not bypassed)', afterOuter);
            out.put('node BEFORE_INSERT rows counted for a later 1-row insert (expected 1)', StressProbe.get('count.StressNode__c.BEFORE_INSERT') - afterOuter);
            out.put('masters inserted (expected 2, one per chunk)', [SELECT COUNT() FROM StressMaster__c WHERE Name LIKE 'chunk master%']);
            out.put('nodes written by master handler', [SELECT COUNT() FROM StressNode__c WHERE Status__c = 'FROM_MASTER']);
            out.put('bypass set calls', StressProbe.get('nestedBypass.set'));
        }
        out.put('counters', StressProbe.counters.clone());
        out.put('runs', StressProbe.runsByKey.clone());
    } catch (Exception e) {
        out.put('exception', e.getTypeName() + ': ' + e.getMessage().left(400));
    }
    Database.rollback(sp);
    r.put(c, out);
}
TriggerOrchestrator.bypass().clear();
StressRegistry.clear();
StressProbe.emit('c4-bypass', r);
