public class StressServiceRules {
    public class StampPopulator implements BeforeUpdate.Populator, BeforeUpdate.RecursionGuard {
        public Integer maxRunsPerRecordOnBeforeUpdate() {
            return (Integer) StressConfig.knob('sameNameGuard', 1);
        }

        public Boolean populateOnBeforeUpdateWhen(TriggerTypes.UpdateRecord record) {
            return record.isChanged(StressNode__c.Value__c);
        }

        public void populateOnBeforeUpdate(TriggerTypes.UpdateRecord record) {
            record.put(StressNode__c.Trail__c, ((String) record.get(StressNode__c.Trail__c) ?? '') + 'StressServiceRules;');
        }
    }

    public class NoteWriter implements AfterUpdate.Writer {
        public Boolean writeOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
            return record.isChanged(StressNode__c.Value__c) && record.isNotNull(StressNode__c.Parent__c);
        }

        public void writeOnAfterUpdate(TriggerTypes.UpdateRecord record, TriggerTypes.UnitOfWork unitOfWork) {
            unitOfWork.toUpdate(new StressNode__c(Id = (Id) record.get(StressNode__c.Parent__c), Note__c = 'StressServiceRules'));
        }
    }
}
