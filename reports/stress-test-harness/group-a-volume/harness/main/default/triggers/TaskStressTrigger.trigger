trigger TaskStressTrigger on Task(before insert, after insert, before update, after update, before delete, after delete, after undelete) {
    TriggerOrchestrator.run(new StressOrchestrator());
}
