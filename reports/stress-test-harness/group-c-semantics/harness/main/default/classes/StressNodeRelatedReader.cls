public virtual class StressNodeRelatedReader implements BeforeInsert.Validator, BeforeInsert.RelatedQuery, BeforeUpdate.Validator, BeforeUpdate.RelatedQuery {
    public Map<String, BeforeInsert.RecordsProvider> queryRelatedOnBeforeInsert() {
        return new Map<String, BeforeInsert.RecordsProvider>{ 'siblings' => new InsertSiblings() };
    }

    public Boolean addErrorOnBeforeInsertWhen(TriggerTypes.InsertRecord record) {
        return record.getRelated('siblings').getAllWhereKeyEquals(record.get(StressNode__c.Parent__c)).size() > 1000000;
    }

    public void addErrorOnBeforeInsert(TriggerTypes.RejectableInsertRecord record) {
        record.addError('Too many siblings');
    }

    public Map<String, BeforeUpdate.RecordsProvider> queryRelatedOnBeforeUpdate() {
        return new Map<String, BeforeUpdate.RecordsProvider>{ 'siblings' => new UpdateSiblings() };
    }

    public Boolean addErrorOnBeforeUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.getRelated('siblings').getAllWhereKeyEquals(record.get(StressNode__c.Parent__c)).size() > 1000000;
    }

    public void addErrorOnBeforeUpdate(TriggerTypes.RejectableUpdateRecord record) {
        record.addError('Too many siblings');
    }

    public class InsertSiblings implements BeforeInsert.RecordsProvider {
        public List<SObject> query(TriggerTypes.InsertRecords records) {
            Set<Id> parentIds = records.getIdsOf(StressNode__c.Parent__c);
            return [SELECT Id, Parent__c FROM StressNode__c WHERE Parent__c IN :parentIds];
        }

        public String keyOf(SObject row) {
            return ((StressNode__c) row).Parent__c;
        }
    }

    public class UpdateSiblings implements BeforeUpdate.RecordsProvider {
        public List<SObject> query(TriggerTypes.UpdateRecords records) {
            Set<Id> parentIds = records.getIdsOf(StressNode__c.Parent__c);
            return [SELECT Id, Parent__c FROM StressNode__c WHERE Parent__c IN :parentIds];
        }

        public String keyOf(SObject row) {
            return ((StressNode__c) row).Parent__c;
        }
    }
}
