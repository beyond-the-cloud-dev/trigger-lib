public class StressKeyCurrentWriter implements AfterInsert.Writer {
    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return record.equals(StressNode__c.Status__c, 'ROTATE');
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        unitOfWork.toInsert(new StressNode__c(Name = 'current summary', Key__c = 'CURRENT', Status__c = 'SUMMARY'));
    }
}
