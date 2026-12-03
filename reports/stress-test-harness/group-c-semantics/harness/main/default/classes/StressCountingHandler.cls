public class StressCountingHandler implements BeforeInsert.Populator, BeforeUpdate.Populator, AfterInsert.Dispatcher {
    public Boolean populateOnBeforeInsertWhen(TriggerTypes.InsertRecord record) {
        StressProbe.inc('count.' + record.getNewSObject().getSObjectType() + '.BEFORE_INSERT');
        return false;
    }

    public void populateOnBeforeInsert(TriggerTypes.InsertRecord record) {
        return;
    }

    public Boolean populateOnBeforeUpdateWhen(TriggerTypes.UpdateRecord record) {
        StressProbe.inc('count.' + record.getNewSObject().getSObjectType() + '.BEFORE_UPDATE');
        return false;
    }

    public void populateOnBeforeUpdate(TriggerTypes.UpdateRecord record) {
        return;
    }

    public Boolean dispatchOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        StressProbe.inc('count.' + record.getNewSObject().getSObjectType() + '.AFTER_INSERT');
        return false;
    }

    public void dispatchOnAfterInsert(TriggerTypes.InsertRecords records) {
        return;
    }
}
