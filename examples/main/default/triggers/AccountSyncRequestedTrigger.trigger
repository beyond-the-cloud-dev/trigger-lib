trigger AccountSyncRequestedTrigger on AccountSyncRequested__e(after insert) {
    TriggerOrchestrator.run(new AccountSyncRequestedTriggerOrchestrator());
}
