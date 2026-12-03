public virtual class StressCoeWriter implements AfterInsert.Writer, AfterInsert.ContinueOnError {
    private String cachedName;

    public String handlerName() {
        if (this.cachedName == null) {
            this.cachedName = String.valueOf(this).substringBefore(':');
        }
        return this.cachedName;
    }

    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return record.equals(StressNode__c.Status__c, 'COE');
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        Integer index = ((Decimal) record.get(StressNode__c.Level__c) ?? 0).intValue();
        if (Math.mod(index, (Integer) StressConfig.knob('coeThrowEvery', 50)) == 0) {
            throw new StressException(this.handlerName() + ' failed on ' + record.getId());
        }
        if (StressConfig.knob('coeRegister', false) == true) {
            unitOfWork.toUpdate(new StressNode__c(Id = (Id) record.get(StressNode__c.Parent__c), Note__c = this.handlerName()));
        }
    }
}
