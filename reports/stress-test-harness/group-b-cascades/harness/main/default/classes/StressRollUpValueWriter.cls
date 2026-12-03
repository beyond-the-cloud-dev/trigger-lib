public class StressRollUpValueWriter implements AfterUpdate.Writer, AfterUpdate.RelatedQuery, AfterUpdate.ParentQuery, AfterUpdate.Finalizer {
    private TriggerTypes.UnitOfWork unitOfWork;
    private Map<Id, TriggerTypes.UpdateRecord> childByParentId = new Map<Id, TriggerTypes.UpdateRecord>();

    public Map<SObjectField, TriggerTypes.ParentFields> queryParentsOnAfterUpdate() {
        return new Map<SObjectField, TriggerTypes.ParentFields>{ StressNode__c.Parent__c => TriggerTypes.ParentFields.with(StressNode__c.Counter__c, StressNode__c.Rollup__c) };
    }

    public Map<String, AfterUpdate.RecordsProvider> queryRelatedOnAfterUpdate() {
        return new Map<String, AfterUpdate.RecordsProvider>{ 'siblings' => new SiblingsProvider() };
    }

    public Boolean writeOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isNotNull(StressNode__c.Parent__c) && record.isChanged(StressNode__c.Value__c);
    }

    public void writeOnAfterUpdate(TriggerTypes.UpdateRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        StressProbe.inc('rollUpValue.actions');
        this.unitOfWork = unitOfWork;
        record.getRelated('siblings');
        record.getNewParent(StressNode__c.Parent__c);
        this.childByParentId.put((Id) record.get(StressNode__c.Parent__c), record);
    }

    public void finalizeOnAfterUpdate(TriggerTypes.UpdateRecords records) {
        StressProbe.inc('rollUpValue.finalize');
        for (Id parentId : this.childByParentId.keySet()) {
            TriggerTypes.UpdateRecord child = this.childByParentId.get(parentId);
            Decimal total = 0;
            for (SObject sibling : child.getRelated('siblings').getAllWhereKeyEquals(parentId)) {
                total += (Decimal) sibling.get('Value__c') ?? 0;
            }
            StressNode__c parent = (StressNode__c) child.getNewParent(StressNode__c.Parent__c);
            StressProbe.event('rollUpValue parent counter read=' + parent.Counter__c + ' total=' + total);
            this.unitOfWork.toUpdate(new StressNode__c(Id = parentId, Rollup__c = total, Counter__c = (parent.Counter__c ?? 0) + 1));
        }
    }

    private without sharing class SiblingsProvider implements AfterUpdate.RecordsProvider {
        public List<SObject> query(TriggerTypes.UpdateRecords records) {
            Set<Id> parentIds = records.getIdsOf(StressNode__c.Parent__c);
            return [SELECT Id, Parent__c, Value__c FROM StressNode__c WHERE Parent__c IN :parentIds];
        }

        public String keyOf(SObject row) {
            return String.valueOf(row.get('Parent__c'));
        }
    }
}
