public virtual class StressNodePopulator implements BeforeInsert.Populator, BeforeUpdate.Populator {
    private String cachedName;

    public String handlerName() {
        if (this.cachedName == null) {
            this.cachedName = String.valueOf(this).substringBefore(':');
        }
        return this.cachedName;
    }

    public Boolean populateOnBeforeInsertWhen(TriggerTypes.InsertRecord record) {
        return StressConfig.populatorMode != 'NOOP' && record.isNotNull(StressNode__c.Name);
    }

    public void populateOnBeforeInsert(TriggerTypes.InsertRecord record) {
        if (StressConfig.populatorMode == 'TRAIL') {
            record.put(StressNode__c.Trail__c, ((String) record.get(StressNode__c.Trail__c) ?? '') + this.handlerName() + ';');
            return;
        }
        record.put(StressNode__c.Counter__c, ((Decimal) record.get(StressNode__c.Counter__c) ?? 0) + 1);
    }

    public Boolean populateOnBeforeUpdateWhen(TriggerTypes.UpdateRecord record) {
        return StressConfig.populatorMode != 'NOOP' && record.isChanged(StressNode__c.Value__c);
    }

    public void populateOnBeforeUpdate(TriggerTypes.UpdateRecord record) {
        if (StressConfig.populatorMode == 'TRAIL') {
            record.put(StressNode__c.Trail__c, ((String) record.get(StressNode__c.Trail__c) ?? '') + this.handlerName() + ';');
            return;
        }
        record.put(StressNode__c.Counter__c, ((Decimal) record.get(StressNode__c.Counter__c) ?? 0) + 1);
    }
}
