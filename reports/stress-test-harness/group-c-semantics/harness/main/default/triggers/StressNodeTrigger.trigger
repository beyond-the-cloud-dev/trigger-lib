trigger StressNodeTrigger on StressNode__c(before insert, after insert, before update, after update, before delete, after delete, after undelete) {
    if (StressPlain.active) {
        StressPlain.run();
        return;
    }
    StressLegacy.run();
    TriggerOrchestrator.run(new StressOrchestrator());
}
