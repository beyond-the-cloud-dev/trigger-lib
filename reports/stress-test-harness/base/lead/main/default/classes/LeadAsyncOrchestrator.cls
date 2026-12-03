public without sharing class LeadAsyncOrchestrator implements TriggerOrchestrator.AfterUpdate {
    public List<AfterUpdate.Handler> afterUpdateHandlers() {
        return new List<AfterUpdate.Handler>{ new LeadRatingSyncDispatcher(), new LeadRatingAuditDispatcher() };
    }
}
