public class StressSharedNoteWriter implements AfterUpdate.Writer {
    public Boolean writeOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isChanged(StressNode__c.Value__c) && record.isNotNull(StressNode__c.Parent__c);
    }

    public void writeOnAfterUpdate(TriggerTypes.UpdateRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        unitOfWork.toUpdate(new StressNode__c(Id = (Id) record.get(StressNode__c.Parent__c), Note__c = 'shared writer, listed first'));
    }
}
