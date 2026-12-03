public class StressEventMasterWriter implements AfterInsert.Writer {
    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return true;
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        unitOfWork.toInsert(new StressMaster__c(Name = ('event ' + (String) record.get(StressImmediate__e.Note__c)).left(80)));
    }
}
