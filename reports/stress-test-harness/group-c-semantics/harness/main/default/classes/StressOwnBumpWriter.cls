public class StressOwnBumpWriter implements AfterUpdate.Writer, AfterUpdate.OwnUnitOfWork {
    public DML.Committable ownUnitOfWorkOnAfterUpdate() {
        return new DML().systemMode().withoutSharing();
    }

    public Boolean writeOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isChanged(StressNode__c.Value__c) && record.equals(StressNode__c.Status__c, 'LOSTUPD') && record.isNotNull(StressNode__c.Parent__c);
    }

    public void writeOnAfterUpdate(TriggerTypes.UpdateRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        unitOfWork.toInsert(new StressNode__c(Name = 'bump', Parent__c = (Id) record.get(StressNode__c.Parent__c), Status__c = 'BUMP'));
    }
}
