public virtual class StressNodeDispatcher implements AfterInsert.Dispatcher, AfterUpdate.Dispatcher {
    public Boolean dispatchOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return StressConfig.knob('dispatcherQualifies', true) == true;
    }

    public void dispatchOnAfterInsert(TriggerTypes.InsertRecords records) {
        StressProbe.inc('dispatcher.records', records.size());
    }

    public Boolean dispatchOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return StressConfig.knob('dispatcherQualifies', true) == true;
    }

    public void dispatchOnAfterUpdate(TriggerTypes.UpdateRecords records) {
        StressProbe.inc('dispatcher.records', records.size());
    }
}
