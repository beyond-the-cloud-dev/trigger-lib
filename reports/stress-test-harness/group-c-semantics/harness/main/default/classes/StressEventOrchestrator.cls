public without sharing class StressEventOrchestrator implements TriggerOrchestrator.AfterInsert {
    public List<AfterInsert.Handler> afterInsertHandlers() {
        return new List<AfterInsert.Handler>{ new StressEventMasterWriter() };
    }
}
