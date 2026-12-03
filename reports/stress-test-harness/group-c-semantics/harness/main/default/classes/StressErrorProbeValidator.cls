public class StressErrorProbeValidator implements BeforeInsert.Validator, BeforeUpdate.Validator {
    public Boolean addErrorOnBeforeInsertWhen(TriggerTypes.InsertRecord record) {
        return record.equals(StressNode__c.Status__c, 'PROBE');
    }

    public void addErrorOnBeforeInsert(TriggerTypes.RejectableInsertRecord record) {
        SObject row = record.getNewSObject();
        for (String spec : (List<String>) StressConfig.knob('probeErrors', new List<String>())) {
            if (spec.startsWith('F:')) {
                String fieldName = spec.substringBetween('F:', ':');
                record.addError(StressNode__c.SObjectType.getDescribe().fields.getMap().get(fieldName), spec.substringAfter('F:' + fieldName + ':'));
            } else {
                record.addError(spec.substringAfter('R:'));
            }
            StressProbe.event('after ' + spec + ' -> getErrors().size()=' + row.getErrors().size());
        }
        List<String> messages = new List<String>();
        for (Database.Error error : row.getErrors()) {
            messages.add(error.getFields() + '|' + error.getMessage());
        }
        StressProbe.event('final getErrors(): ' + String.join(messages, ' || '));
    }

    public Boolean addErrorOnBeforeUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.equals(StressNode__c.Status__c, 'PROBE');
    }

    public void addErrorOnBeforeUpdate(TriggerTypes.RejectableUpdateRecord record) {
        for (String spec : (List<String>) StressConfig.knob('probeErrors', new List<String>())) {
            record.addError(spec.substringAfter('R:'));
        }
    }
}
