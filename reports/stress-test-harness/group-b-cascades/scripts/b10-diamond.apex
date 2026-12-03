Map<String, Object> r = new Map<String, Object>();
StressProbe.traceRuns = true;
List<String> variants = new List<String>{ 'V1 shared push-down', 'V2 own-unit push-down', 'V3 reset+spawn in one writer' };
for (String variant : variants) {
    Savepoint sp = Database.setSavepoint();
    try {
        StressRegistry.clear();
        StressProbe.event('=== ' + variant);
        Integer runsBefore = StressProbe.runs;
        Integer logBefore = StressLogger.logCalls;
        StressNode__c parent = new StressNode__c(Name = 'P', Value__c = 1, Counter__c = 0, Rollup__c = 5, Status__c = 'NEW');
        insert parent;
        List<StressNode__c> children = new List<StressNode__c>();
        for (Integer i = 0; i < 3; i++) {
            children.add(new StressNode__c(Name = 'C' + i, Value__c = 1, Parent__c = parent.Id));
        }
        insert children;
        if (variant.startsWith('V1')) {
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_UPDATE, new List<Object>{ StressPushDownWriter.class, StressRollUpValueWriter.class, StressParentCounterWriter.class });
            update new StressNode__c(Id = parent.Id, Value__c = 2);
        } else if (variant.startsWith('V2')) {
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_UPDATE, new List<Object>{ StressPushDownOwnWriter.class, StressRollUpValueWriter.class, StressParentCounterWriter.class });
            update new StressNode__c(Id = parent.Id, Value__c = 2);
        } else {
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_UPDATE, new List<Object>{ StressResetSpawnWriter.class });
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressRollupWriter.class });
            update new StressNode__c(Id = parent.Id, Status__c = 'RESET');
        }
        StressNode__c parentAfter = [SELECT Value__c, Counter__c, Rollup__c, Status__c FROM StressNode__c WHERE Id = :parent.Id];
        List<Decimal> childValues = new List<Decimal>();
        for (StressNode__c child : [SELECT Value__c FROM StressNode__c WHERE Parent__c = :parent.Id AND Name LIKE 'C%']) {
            childValues.add(child.Value__c);
        }
        r.put(variant, new Map<String, Object>{
            'parent Value/Counter/Rollup' => parentAfter.Value__c + ' / ' + parentAfter.Counter__c + ' / ' + parentAfter.Rollup__c,
            'children Value' => childValues,
            'runs' => StressProbe.runs - runsBefore,
            'errorsLogged' => StressLogger.logCalls - logBefore
        });
    } catch (Exception e) {
        r.put(variant + ' exception', e.getTypeName() + ': ' + e.getMessage().left(400));
    }
    Database.rollback(sp);
}
r.put('expected', 'V1/V2: parent 2 / 2 / 6 (Counter: +1 own writer, +1 roll-up), children [2,2,2]; V3: Rollup 0 then +1 from the spawned child = 1');
StressProbe.emit('b10-diamond', r);
