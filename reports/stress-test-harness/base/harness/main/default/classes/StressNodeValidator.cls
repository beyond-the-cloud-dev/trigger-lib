public virtual class StressNodeValidator implements BeforeInsert.Validator, BeforeUpdate.Validator, BeforeDelete.Validator {
    private String cachedName;

    public String handlerName() {
        if (this.cachedName == null) {
            this.cachedName = String.valueOf(this).substringBefore(':');
        }
        return this.cachedName;
    }

    public Boolean addErrorOnBeforeInsertWhen(TriggerTypes.InsertRecord record) {
        return record.equals(StressNode__c.Status__c, 'INVALID');
    }

    public void addErrorOnBeforeInsert(TriggerTypes.RejectableInsertRecord record) {
        SObjectField field = this.errorField();
        if (field == null) {
            record.addError(this.errorMessage());
            return;
        }
        record.addError(field, this.errorMessage());
    }

    public Boolean addErrorOnBeforeUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.equals(StressNode__c.Status__c, 'INVALID');
    }

    public void addErrorOnBeforeUpdate(TriggerTypes.RejectableUpdateRecord record) {
        SObjectField field = this.errorField();
        if (field == null) {
            record.addError(this.errorMessage());
            return;
        }
        record.addError(field, this.errorMessage());
    }

    public Boolean addErrorOnBeforeDeleteWhen(TriggerTypes.DeleteRecord record) {
        return record.equals(StressNode__c.Status__c, 'UNDELETABLE');
    }

    public void addErrorOnBeforeDelete(TriggerTypes.RejectableDeleteRecord record) {
        SObjectField field = this.errorField();
        if (field == null) {
            record.addError(this.errorMessage());
            return;
        }
        record.addError(field, this.errorMessage());
    }

    private SObjectField errorField() {
        String mode = StressConfig.validatorMode;
        if (mode == 'FIELD_DIFF' || mode == 'FIELD_SAME') {
            return StressNode__c.Note__c;
        }
        if (mode == 'FIELD_SPREAD') {
            List<SObjectField> fields = new List<SObjectField>{ StressNode__c.Note__c, StressNode__c.Status__c, StressNode__c.Key__c, StressNode__c.Value__c, StressNode__c.Level__c };
            Integer index = Math.mod(Integer.valueOf(this.handlerName().right(3)), fields.size());
            return fields[index];
        }
        if (mode == 'MIXED' && this.handlerName().right(3) != '001') {
            return StressNode__c.Note__c;
        }
        return null;
    }

    private String errorMessage() {
        String mode = StressConfig.validatorMode;
        if (mode == 'RECORD_SAME' || mode == 'FIELD_SAME') {
            return 'The record is invalid';
        }
        return this.handlerName() + ' rejects the record';
    }
}
