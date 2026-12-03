public class StressNestedBypassWriter implements AfterInsert.Writer, AfterInsert.Finalizer {
    private TriggerTypes.UnitOfWork unitOfWork;

    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return true;
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        String style = (String) StressConfig.knob('nestedBypassStyle', 'NEVER_CLEARED');
        TriggerOrchestrator.bypass().sObject(StressNode__c.SObjectType);
        StressProbe.inc('nestedBypass.set');
        try {
            this.unitOfWork = unitOfWork;
            unitOfWork.toInsert(new StressNode__c(Name = 'written by master handler', Status__c = 'FROM_MASTER'));
        } finally {
            if (style == 'FINALLY') {
                TriggerOrchestrator.bypass().clearFor(StressNode__c.SObjectType);
            }
        }
    }

    public void finalizeOnAfterInsert(TriggerTypes.InsertRecords records) {
        if (StressConfig.knob('nestedBypassStyle', 'NEVER_CLEARED') == 'FINALIZER') {
            TriggerOrchestrator.bypass().clearFor(StressNode__c.SObjectType);
        }
    }
}
