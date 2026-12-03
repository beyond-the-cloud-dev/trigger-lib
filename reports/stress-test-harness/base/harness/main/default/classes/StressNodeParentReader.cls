public virtual class StressNodeParentReader implements BeforeInsert.Validator, BeforeInsert.ParentQuery, BeforeUpdate.Validator, BeforeUpdate.ParentQuery {
    public Map<SObjectField, TriggerTypes.ParentFields> queryParentsOnBeforeInsert() {
        return new Map<SObjectField, TriggerTypes.ParentFields>{ StressNode__c.Parent__c => TriggerTypes.ParentFields.with(StressNode__c.Rollup__c, StressNode__c.Name) };
    }

    public Boolean addErrorOnBeforeInsertWhen(TriggerTypes.InsertRecord record) {
        return ((StressNode__c) record.getNewParent(StressNode__c.Parent__c))?.Rollup__c == -12345;
    }

    public void addErrorOnBeforeInsert(TriggerTypes.RejectableInsertRecord record) {
        record.addError('Impossible parent');
    }

    public Map<SObjectField, TriggerTypes.ParentFields> queryParentsOnBeforeUpdate() {
        return new Map<SObjectField, TriggerTypes.ParentFields>{ StressNode__c.Parent__c => TriggerTypes.ParentFields.with(StressNode__c.Rollup__c, StressNode__c.Name) };
    }

    public Boolean addErrorOnBeforeUpdateWhen(TriggerTypes.UpdateRecord record) {
        return ((StressNode__c) record.getNewParent(StressNode__c.Parent__c))?.Rollup__c == -12345;
    }

    public void addErrorOnBeforeUpdate(TriggerTypes.RejectableUpdateRecord record) {
        record.addError('Impossible parent');
    }
}
