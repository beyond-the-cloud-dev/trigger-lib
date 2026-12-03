trigger StressImmediateTrigger on StressImmediate__e(after insert) {
    TriggerOrchestrator.run(new StressEventOrchestrator());
}
