public class StressBypassingWriter implements AfterUpdate.Writer {
    public Boolean writeOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isChanged(StressNode__c.Value__c) && record.isNotNull(StressNode__c.Parent__c);
    }

    public void writeOnAfterUpdate(TriggerTypes.UpdateRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        TriggerOrchestrator.bypass().sObject(StressMaster__c.SObjectType);
        try {
            unitOfWork.toInsert(new StressMaster__c(Name = 'written while bypassed'));
        } finally {
            TriggerOrchestrator.bypass().clearFor(StressMaster__c.SObjectType);
        }
    }
}
