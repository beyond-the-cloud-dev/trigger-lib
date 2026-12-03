public virtual class StressSelfLoopNoteWriter implements AfterUpdate.Writer {
    public Boolean writeOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.equals(StressNode__c.Status__c, 'LOOP');
    }

    public void writeOnAfterUpdate(TriggerTypes.UpdateRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        StressProbe.inc('selfLoopNote.actions');
        unitOfWork.toUpdate(new StressNode__c(Id = record.getId(), Note__c = 'n' + record.get(StressNode__c.Counter__c)));
    }
}
