public without sharing class StressHeapProbe implements BeforeInsert.Populator, BeforeUpdate.Populator, AfterInsert.Dispatcher, AfterUpdate.Dispatcher, BeforeDelete.Validator {
    public static Integer peakHeap = 0;
    public static Integer samples = 0;

    public static Integer firstCpu = null;
    public static Integer lastCpu = null;
    public static Boolean sampleHeap = true;
    public static Integer sampleEvery = 1;

    public static void reset() {
        peakHeap = 0;
        samples = 0;
        firstCpu = null;
        lastCpu = null;
    }

    private static Boolean sample() {
        Integer cpu = Limits.getCpuTime();
        if (firstCpu == null) {
            firstCpu = cpu;
        }
        lastCpu = cpu;
        if (sampleHeap && Math.mod(samples, sampleEvery) == sampleEvery - 1) {
            Integer heap = Limits.getHeapSize();
            if (heap > peakHeap) {
                peakHeap = heap;
            }
        }
        samples++;
        return false;
    }

    public Boolean populateOnBeforeInsertWhen(TriggerTypes.InsertRecord record) {
        return sample();
    }

    public void populateOnBeforeInsert(TriggerTypes.InsertRecord record) {
        return;
    }

    public Boolean populateOnBeforeUpdateWhen(TriggerTypes.UpdateRecord record) {
        return sample();
    }

    public void populateOnBeforeUpdate(TriggerTypes.UpdateRecord record) {
        return;
    }

    public Boolean dispatchOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return sample();
    }

    public void dispatchOnAfterInsert(TriggerTypes.InsertRecords records) {
        return;
    }

    public Boolean dispatchOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return sample();
    }

    public void dispatchOnAfterUpdate(TriggerTypes.UpdateRecords records) {
        return;
    }

    public Boolean addErrorOnBeforeDeleteWhen(TriggerTypes.DeleteRecord record) {
        return sample();
    }

    public void addErrorOnBeforeDelete(TriggerTypes.RejectableDeleteRecord record) {
        return;
    }
}
