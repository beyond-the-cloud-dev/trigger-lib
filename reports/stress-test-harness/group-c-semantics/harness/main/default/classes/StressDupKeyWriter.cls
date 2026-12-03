public class StressDupKeyWriter implements AfterInsert.Writer {
    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return record.equals(StressNode__c.Status__c, 'DUPKEY') && record.isNotNull(StressNode__c.Parent__c);
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        unitOfWork.toUpdate(new StressNode__c(Id = (Id) record.get(StressNode__c.Parent__c), Key__c = (String) StressConfig.knob('dupKey', 'DUP-1')));
    }
}
