public class StressOwnNoteWriter implements AfterUpdate.Writer, AfterUpdate.OwnUnitOfWork {
    public DML.Committable ownUnitOfWorkOnAfterUpdate() {
        return new DML().systemMode().withoutSharing().combineOnDuplicate();
    }

    public Boolean writeOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isChanged(StressNode__c.Value__c) && record.isNotNull(StressNode__c.Parent__c);
    }

    public void writeOnAfterUpdate(TriggerTypes.UpdateRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        unitOfWork.toUpdate(new StressNode__c(Id = (Id) record.get(StressNode__c.Parent__c), Note__c = 'own writer, listed second'));
    }
}
