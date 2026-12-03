public with sharing class AccountSyncDispatcher implements AfterInsert.Dispatcher {
    @TestVisible
    private static Boolean isTargetSystemAvailable = true;

    public Boolean dispatchOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return record.isNotNull(AccountSyncRequested__e.AccountId__c);
    }

    public void dispatchOnAfterInsert(TriggerTypes.InsertRecords records) {
        if (!isTargetSystemAvailable) {
            // The platform delivers the batch again later
            throw new EventBus.RetryableException('The target system is not available.');
        }
    }
}
