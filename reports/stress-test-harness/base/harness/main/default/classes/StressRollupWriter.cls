public class StressRollupWriter implements AfterInsert.Writer, AfterInsert.ParentQuery, AfterInsert.Finalizer {
    private TriggerTypes.UnitOfWork unitOfWork;
    private Map<Id, Decimal> rollupByParentId = new Map<Id, Decimal>();
    private Map<Id, Integer> addedByParentId = new Map<Id, Integer>();

    public Map<SObjectField, TriggerTypes.ParentFields> queryParentsOnAfterInsert() {
        return new Map<SObjectField, TriggerTypes.ParentFields>{ StressNode__c.Parent__c => TriggerTypes.ParentFields.with(StressNode__c.Rollup__c) };
    }

    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return record.equals(StressNode__c.Status__c, 'ROLLUP') && record.isNotNull(StressNode__c.Parent__c);
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        this.unitOfWork = unitOfWork;
        StressNode__c parent = (StressNode__c) record.getNewParent(StressNode__c.Parent__c);
        this.rollupByParentId.put(parent.Id, parent.Rollup__c ?? 0);
        this.addedByParentId.put(parent.Id, (this.addedByParentId.get(parent.Id) ?? 0) + 1);
    }

    public void finalizeOnAfterInsert(TriggerTypes.InsertRecords records) {
        StressProbe.inc('rollup.finalize');
        for (Id parentId : this.addedByParentId.keySet()) {
            this.unitOfWork.toUpdate(new StressNode__c(Id = parentId, Rollup__c = this.rollupByParentId.get(parentId) + this.addedByParentId.get(parentId)));
        }
    }
}
