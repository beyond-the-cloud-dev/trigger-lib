public class StressSummaryUpsertWriter implements AfterInsert.Writer {
    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return record.equals(StressNode__c.Status__c, 'SUMUP') && record.isNotNull(StressNode__c.Parent__c);
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        unitOfWork.toUpsert(
            new StressNode__c(Name = 'Summary', Key__c = 'SUM-' + record.get(StressNode__c.Parent__c), Status__c = 'SUMMARY', Note__c = 'last child ' + record.getId()),
            StressNode__c.Key__c
        );
    }
}
