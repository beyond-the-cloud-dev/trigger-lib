public virtual class StressWatchDispatcher implements AfterUpdate.Dispatcher {
    public Boolean dispatchOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        Boolean qualifies = record.isChanged((SObjectField) StressConfig.knob('watchField', StressNode__c.Rollup__c));
        if (qualifies) {
            StressProbe.inc(this.counterName() + '.qualified');
        }
        return qualifies;
    }

    public void dispatchOnAfterUpdate(TriggerTypes.UpdateRecords records) {
        StressProbe.inc(this.counterName() + '.dispatched', records.size());
    }

    protected virtual String counterName() {
        return 'watch';
    }
}
