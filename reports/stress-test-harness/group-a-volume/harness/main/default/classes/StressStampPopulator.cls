public virtual class StressStampPopulator implements BeforeUpdate.Populator {
    private String marker;

    public StressStampPopulator(String marker) {
        this.marker = marker;
    }

    public Boolean populateOnBeforeUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isChanged(StressNode__c.Value__c);
    }

    public void populateOnBeforeUpdate(TriggerTypes.UpdateRecord record) {
        StressProbe.inc('stamp.' + this.marker);
        record.put(StressNode__c.Trail__c, ((String) record.get(StressNode__c.Trail__c) ?? '') + this.marker + ';');
    }
}
