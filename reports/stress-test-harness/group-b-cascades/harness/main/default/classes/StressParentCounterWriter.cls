public class StressParentCounterWriter implements AfterUpdate.Writer {
    public Boolean writeOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isNull(StressNode__c.Parent__c) && record.isChanged(StressNode__c.Value__c);
    }

    public void writeOnAfterUpdate(TriggerTypes.UpdateRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        StressProbe.inc('parentCounter.actions');
        StressProbe.event('parentCounter counter read=' + record.get(StressNode__c.Counter__c));
        unitOfWork.toUpdate(new StressNode__c(Id = record.getId(), Counter__c = ((Decimal) record.get(StressNode__c.Counter__c) ?? 0) + 1));
    }
}
