public without sharing class StressBigTextWriter implements AfterInsert.Writer {
    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return record.equals(StressNode__c.Status__c, 'BIGTEXT');
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        Integer textSize = (Integer) StressConfig.knob('textSize', 1000);
        unitOfWork.toUpdate(new StressNode__c(Id = record.getId(), Trail__c = ('payload-' + record.getId()).rightPad(textSize, 'x')));
    }
}
