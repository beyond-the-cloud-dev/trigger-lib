public class StressStaleCounterWriter implements AfterUpdate.Writer, AfterUpdate.ParentQuery {
    public Map<SObjectField, TriggerTypes.ParentFields> queryParentsOnAfterUpdate() {
        return new Map<SObjectField, TriggerTypes.ParentFields>{ StressNode__c.Parent__c => TriggerTypes.ParentFields.with(StressNode__c.Counter__c) };
    }

    public Boolean writeOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isChanged(StressNode__c.Value__c) && record.equals(StressNode__c.Status__c, 'LOSTUPD') && record.isNotNull(StressNode__c.Parent__c);
    }

    public void writeOnAfterUpdate(TriggerTypes.UpdateRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        StressNode__c parent = (StressNode__c) record.getNewParent(StressNode__c.Parent__c);
        StressProbe.event('StressStaleCounterWriter read parent Counter__c=' + parent.Counter__c + ', registers ' + ((parent.Counter__c ?? 0) + 1));
        unitOfWork.toUpdate(new StressNode__c(Id = parent.Id, Counter__c = (parent.Counter__c ?? 0) + 1));
    }
}
