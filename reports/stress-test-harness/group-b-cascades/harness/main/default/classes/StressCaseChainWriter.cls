public class StressCaseChainWriter implements AfterInsert.Writer {
    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return record.equals(Case.Subject, 'CHAIN');
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        unitOfWork.toInsert(new Task(Subject = 'CHAIN', WhatId = record.getId(), ActivityDate = Date.today()));
    }
}
