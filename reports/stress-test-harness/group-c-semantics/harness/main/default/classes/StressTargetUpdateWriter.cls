public class StressTargetUpdateWriter implements AfterInsert.Writer {
    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return record.equals(StressNode__c.Status__c, 'UPSERT');
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        unitOfWork.toUpdate(new StressNode__c(Id = (Id) StressConfig.knob('targetId', null), Note__c = 'StressTargetUpdateWriter', Value__c = 7));
    }
}
