public class StressKeyArchiveWriter implements AfterInsert.Writer {
    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return record.equals(StressNode__c.Status__c, 'ROTATE');
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        unitOfWork.toUpdate(new StressNode__c(Id = (Id) StressConfig.knob('currentSummaryId', null), Key__c = 'ARCHIVED-' + record.getId(), Status__c = 'ARCHIVED'));
    }
}
