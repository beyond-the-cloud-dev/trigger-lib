public class StressCoeThrowingValidator implements BeforeInsert.Validator, BeforeInsert.ContinueOnError {
    public Boolean addErrorOnBeforeInsertWhen(TriggerTypes.InsertRecord record) {
        return record.equals(StressNode__c.Status__c, 'INVALID') || record.equals(StressNode__c.Name, 'BOOM');
    }

    public void addErrorOnBeforeInsert(TriggerTypes.RejectableInsertRecord record) {
        if (record.equals(StressNode__c.Name, 'BOOM')) {
            throw new StressException('Credit check service unavailable');
        }
        record.addError('StressCoeThrowingValidator rejects the record');
    }
}
