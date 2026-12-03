public class StressMasterPerChunkWriter implements AfterInsert.Writer {
    private Boolean registered = false;

    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return !this.registered && record.equals(StressNode__c.Status__c, 'LEAK');
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        this.registered = true;
        unitOfWork.toInsert(new StressMaster__c(Name = 'chunk master for ' + record.getId()));
    }
}
