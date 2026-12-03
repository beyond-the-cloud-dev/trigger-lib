public virtual class StressUpsertWriter implements AfterInsert.Writer {
    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return record.equals(StressNode__c.Status__c, 'UPSERT');
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        unitOfWork.toUpsert(
            new StressNode__c(Name = 'Summary', Key__c = (String) StressConfig.knob('upsertKey', 'SUMMARY-1'), Status__c = 'SUMMARY', Note__c = String.valueOf(this).substringBefore(':')),
            StressNode__c.Key__c
        );
    }
}
