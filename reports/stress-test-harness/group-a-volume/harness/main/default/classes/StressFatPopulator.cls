public without sharing class StressFatPopulator implements BeforeInsert.Populator {
    public List<StressNode__c> cachedRows = new List<StressNode__c>();
    public Map<String, SObjectField> fieldMap;

    public StressFatPopulator(Integer rows, Boolean withFieldMap) {
        for (Integer i = 0; i < rows; i++) {
            this.cachedRows.add(new StressNode__c(Name = 'cached-row-' + i, Status__c = 'CACHED', Value__c = i));
        }
        if (withFieldMap) {
            this.fieldMap = Account.SObjectType.getDescribe().fields.getMap();
        }
    }

    public Boolean populateOnBeforeInsertWhen(TriggerTypes.InsertRecord record) {
        return false;
    }

    public void populateOnBeforeInsert(TriggerTypes.InsertRecord record) {
        return;
    }
}
