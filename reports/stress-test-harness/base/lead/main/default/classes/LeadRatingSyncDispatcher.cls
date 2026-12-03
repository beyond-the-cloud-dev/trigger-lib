public without sharing class LeadRatingSyncDispatcher implements AfterUpdate.Dispatcher {
    public Boolean dispatchOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isChanged(Lead.Rating) && record.equals(Lead.Description, 'async-probe');
    }

    public void dispatchOnAfterUpdate(TriggerTypes.UpdateRecords records) {
        System.enqueueJob(new LeadAsyncNoopJob('sync ' + records.size()));
    }
}
