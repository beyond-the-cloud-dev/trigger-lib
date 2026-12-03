public class StressResetSpawnWriter implements AfterUpdate.Writer {
    public Boolean writeOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isChangedTo(StressNode__c.Status__c, 'RESET');
    }

    public void writeOnAfterUpdate(TriggerTypes.UpdateRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        StressProbe.inc('resetSpawn.actions');
        unitOfWork.toUpdate(new StressNode__c(Id = record.getId(), Rollup__c = 0));
        unitOfWork.toInsert(new StressNode__c(Name = 'spawned', Parent__c = record.getId(), Status__c = 'ROLLUP'));
    }
}
