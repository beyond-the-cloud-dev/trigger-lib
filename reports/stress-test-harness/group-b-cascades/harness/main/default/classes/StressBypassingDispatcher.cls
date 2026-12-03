public class StressBypassingDispatcher implements AfterInsert.Dispatcher {
    public Boolean dispatchOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        Integer level = ((Decimal) record.get(StressNode__c.Level__c) ?? 0).intValue();
        return record.equals(StressNode__c.Status__c, 'CASCADE') && level == (Integer) StressConfig.knob('bypassLevel', 2);
    }

    public void dispatchOnAfterInsert(TriggerTypes.InsertRecords records) {
        List<StressNode__c> children = new List<StressNode__c>();
        for (TriggerTypes.InsertRecord record : records.getRecords()) {
            Integer level = ((Decimal) record.get(StressNode__c.Level__c) ?? 0).intValue();
            children.add(new StressNode__c(Name = 'L' + (level + 1), Level__c = level + 1, Parent__c = record.getId(), Status__c = 'CASCADE'));
        }
        TriggerOrchestrator.bypass().handler(StressWatchDispatcher.class);
        StressProbe.inc('bypassDispatcher.set');
        try {
            insert children;
        } finally {
            StressProbe.inc('bypassDispatcher.finally');
            TriggerOrchestrator.bypass().clearFor(StressWatchDispatcher.class);
        }
    }
}
