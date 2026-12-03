public class StressBumpParentWriter implements AfterInsert.Writer, AfterInsert.ParentQuery {
    public Map<SObjectField, TriggerTypes.ParentFields> queryParentsOnAfterInsert() {
        return new Map<SObjectField, TriggerTypes.ParentFields>{ StressNode__c.Parent__c => TriggerTypes.ParentFields.with(StressNode__c.Counter__c) };
    }

    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return record.equals(StressNode__c.Status__c, 'BUMP') && record.isNotNull(StressNode__c.Parent__c);
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        StressNode__c parent = (StressNode__c) record.getNewParent(StressNode__c.Parent__c);
        StressProbe.event('StressBumpParentWriter (nested run) read parent Counter__c=' + parent.Counter__c + ', registers ' + ((parent.Counter__c ?? 0) + 100));
        unitOfWork.toUpdate(new StressNode__c(Id = parent.Id, Counter__c = (parent.Counter__c ?? 0) + 100));
    }
}
