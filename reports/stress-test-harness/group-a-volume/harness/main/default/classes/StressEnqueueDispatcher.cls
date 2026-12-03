public class StressEnqueueDispatcher implements AfterInsert.Dispatcher, AfterUpdate.Dispatcher {
    public Boolean dispatchOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return record.equals(StressNode__c.Status__c, 'DISPATCH');
    }

    public void dispatchOnAfterInsert(TriggerTypes.InsertRecords records) {
        this.dispatch(records.size());
    }

    public Boolean dispatchOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isChanged(StressNode__c.Value__c) && record.equals(StressNode__c.Status__c, 'DISPATCH');
    }

    public void dispatchOnAfterUpdate(TriggerTypes.UpdateRecords records) {
        this.dispatch(records.size());
    }

    private void dispatch(Integer size) {
        StressProbe.inc('dispatch.calls');
        StressProbe.inc('dispatch.records', size);
        if (StressConfig.knob('enqueue', false) == true) {
            System.enqueueJob(new StressNoopJob());
            StressProbe.inc('dispatch.enqueued');
        }
        if (StressConfig.knob('publishImmediate', false) == true) {
            EventBus.publish(new StressImmediate__e(Note__c = 'dispatch of ' + size));
            StressProbe.inc('dispatch.published');
        }
    }
}
