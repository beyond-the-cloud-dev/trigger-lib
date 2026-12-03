public with sharing class AccountSyncRequestedTriggerOrchestrator implements TriggerOrchestrator.AfterInsert {
    public List<AfterInsert.Handler> afterInsertHandlers() {
        return new List<AfterInsert.Handler>{ new AccountSyncDispatcher() };
    }
}
