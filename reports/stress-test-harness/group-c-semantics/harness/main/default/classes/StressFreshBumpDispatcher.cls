public class StressFreshBumpDispatcher implements AfterUpdate.Dispatcher {
    public Boolean dispatchOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isChanged(StressNode__c.Value__c) && record.equals(StressNode__c.Status__c, 'LOSTUPD') && record.isNotNull(StressNode__c.Parent__c);
    }

    public void dispatchOnAfterUpdate(TriggerTypes.UpdateRecords records) {
        Set<Id> parentIds = records.getIdsOf(StressNode__c.Parent__c);
        List<StressNode__c> parents = [SELECT Id, Counter__c FROM StressNode__c WHERE Id IN :parentIds];
        for (StressNode__c parent : parents) {
            StressProbe.event('StressFreshBumpDispatcher read parent Counter__c=' + parent.Counter__c + ', writes ' + ((parent.Counter__c ?? 0) + 100) + ' now');
            parent.Counter__c = (parent.Counter__c ?? 0) + 100;
        }
        update parents;
    }
}
