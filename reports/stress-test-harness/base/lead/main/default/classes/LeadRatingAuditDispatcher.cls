public without sharing class LeadRatingAuditDispatcher implements AfterUpdate.Dispatcher {
    public Boolean dispatchOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isChanged(Lead.Rating) && record.equals(Lead.Description, 'async-probe') && record.equals(Lead.Title, 'audit');
    }

    public void dispatchOnAfterUpdate(TriggerTypes.UpdateRecords records) {
        System.enqueueJob(new LeadAsyncNoopJob('audit ' + records.size()));
    }
}
