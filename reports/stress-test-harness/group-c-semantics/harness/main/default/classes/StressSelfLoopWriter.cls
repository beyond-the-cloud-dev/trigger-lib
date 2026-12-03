public virtual class StressSelfLoopWriter implements AfterUpdate.Writer {
    public Boolean writeOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.equals(StressNode__c.Status__c, 'LOOP');
    }

    public void writeOnAfterUpdate(TriggerTypes.UpdateRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        StressProbe.inc('selfLoop.actions');
        unitOfWork.toUpdate(new StressNode__c(Id = record.getId(), Counter__c = ((Decimal) record.get(StressNode__c.Counter__c) ?? 0) + 1));
    }
}
