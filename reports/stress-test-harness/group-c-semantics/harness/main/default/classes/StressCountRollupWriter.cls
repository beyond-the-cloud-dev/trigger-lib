public virtual class StressCountRollupWriter implements AfterInsert.Writer, AfterInsert.ParentQuery, AfterInsert.Finalizer {
    private TriggerTypes.UnitOfWork unitOfWork;
    private Map<Id, Decimal> counterByParentId = new Map<Id, Decimal>();
    private Map<Id, Integer> addedByParentId = new Map<Id, Integer>();

    protected virtual String countedStatus() {
        return 'INCR';
    }

    public Map<SObjectField, TriggerTypes.ParentFields> queryParentsOnAfterInsert() {
        return new Map<SObjectField, TriggerTypes.ParentFields>{ StressNode__c.Parent__c => TriggerTypes.ParentFields.with(StressNode__c.Counter__c) };
    }

    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return record.equals(StressNode__c.Status__c, this.countedStatus()) && record.isNotNull(StressNode__c.Parent__c);
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        this.unitOfWork = unitOfWork;
        StressNode__c parent = (StressNode__c) record.getNewParent(StressNode__c.Parent__c);
        this.counterByParentId.put(parent.Id, parent.Counter__c ?? 0);
        this.addedByParentId.put(parent.Id, (this.addedByParentId.get(parent.Id) ?? 0) + 1);
    }

    public void finalizeOnAfterInsert(TriggerTypes.InsertRecords records) {
        for (Id parentId : this.addedByParentId.keySet()) {
            Decimal target = this.counterByParentId.get(parentId) + this.addedByParentId.get(parentId);
            StressProbe.event(String.valueOf(this).substringBefore(':') + ' read Counter__c=' + this.counterByParentId.get(parentId) + ', adds ' + this.addedByParentId.get(parentId) + ', registers ' + target);
            this.unitOfWork.toUpdate(new StressNode__c(Id = parentId, Counter__c = target));
        }
    }
}
