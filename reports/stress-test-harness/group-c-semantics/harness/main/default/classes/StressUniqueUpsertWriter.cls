public class StressUniqueUpsertWriter implements AfterInsert.Writer {
    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return record.equals(StressNode__c.Status__c, 'UPSERT_UNIQUE');
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        unitOfWork.toUpsert(new StressNode__c(Name = 'Unique summary', Key__c = 'U-' + record.getId(), Status__c = 'SUMMARY'), StressNode__c.Key__c);
    }
}
