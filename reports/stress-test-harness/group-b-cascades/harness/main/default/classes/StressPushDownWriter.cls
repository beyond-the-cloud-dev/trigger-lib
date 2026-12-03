public virtual class StressPushDownWriter implements AfterUpdate.Writer, AfterUpdate.RelatedQuery {
    public Map<String, AfterUpdate.RecordsProvider> queryRelatedOnAfterUpdate() {
        return new Map<String, AfterUpdate.RecordsProvider>{ 'children' => new ChildrenProvider() };
    }

    public Boolean writeOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isNull(StressNode__c.Parent__c) && record.isChanged(StressNode__c.Value__c);
    }

    public void writeOnAfterUpdate(TriggerTypes.UpdateRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        StressProbe.inc('pushDown.actions');
        for (SObject child : record.getRelated('children').getAllWhereKeyEquals(record.getId())) {
            unitOfWork.toUpdate(new StressNode__c(Id = child.Id, Value__c = (Decimal) record.get(StressNode__c.Value__c)));
        }
    }

    private without sharing class ChildrenProvider implements AfterUpdate.RecordsProvider {
        public List<SObject> query(TriggerTypes.UpdateRecords records) {
            Set<Id> parentIds = records.getIds();
            return [SELECT Id, Parent__c, Value__c FROM StressNode__c WHERE Parent__c IN :parentIds];
        }

        public String keyOf(SObject row) {
            return String.valueOf(row.get('Parent__c'));
        }
    }
}
