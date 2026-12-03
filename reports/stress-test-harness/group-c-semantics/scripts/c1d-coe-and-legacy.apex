Map<String, Object> r = new Map<String, Object>();
List<String> cases = new List<String>{ 'D1_V001_then_COE_validator_1row', 'D2_V001_then_COE_validator_partial', 'D3_COE_validator_throws_midway', 'L0_legacy_record_only', 'L1_legacy_record_plus_1_lib_record', 'L2_legacy_field_plus_1_lib_field_same', 'L3_legacy_record_plus_1_lib_field' };
for (String c : cases) {
    Savepoint sp = Database.setSavepoint();
    Integer logBefore = StressLogger.logCalls;
    try {
        StressRegistry.clear();
        StressLegacy.active = c.startsWith('L');
        StressLegacy.mode = c.startsWith('L2') ? 'FIELD' : 'RECORD';
        StressConfig.validatorMode = c.startsWith('L2') ? 'FIELD_SAME' : (c.startsWith('L3') ? 'FIELD_DIFF' : 'RECORD_DIFF');
        List<StressNode__c> rows = new List<StressNode__c>();
        if (c.startsWith('D1')) {
            rows.add(new StressNode__c(Name = 'bad', Status__c = 'INVALID'));
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, new List<Object>{ StressVals.V001.class, StressCoeValidator.class });
        } else if (c.startsWith('D2')) {
            rows.add(new StressNode__c(Name = 'good'));
            rows.add(new StressNode__c(Name = 'bad', Status__c = 'INVALID'));
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, new List<Object>{ StressVals.V001.class, StressCoeValidator.class });
        } else if (c.startsWith('D3')) {
            rows.add(new StressNode__c(Name = 'invalid-0', Status__c = 'INVALID'));
            rows.add(new StressNode__c(Name = 'BOOM'));
            rows.add(new StressNode__c(Name = 'invalid-2', Status__c = 'INVALID'));
            rows.add(new StressNode__c(Name = 'invalid-3', Status__c = 'INVALID'));
            rows.add(new StressNode__c(Name = 'good-4'));
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, new List<Object>{ StressCoeThrowingValidator.class });
        } else {
            for (Integer i = 0; i < 200; i++) {
                rows.add(new StressNode__c(Name = 'r' + i));
            }
            rows[17].Status__c = 'INVALID';
            if (!c.startsWith('L0')) {
                StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, new List<Object>{ StressVals.V001.class });
            }
        }
        List<Database.SaveResult> results = Database.insert(rows, false);
        Integer ok = 0;
        List<String> perRow = new List<String>();
        Map<String, Integer> byMessage = new Map<String, Integer>();
        for (Integer i = 0; i < results.size(); i++) {
            Database.SaveResult sr = results[i];
            String outcome = sr.isSuccess() ? 'SAVED' : sr.getErrors()[0].getStatusCode() + ': ' + sr.getErrors()[0].getMessage().left(150).replace('\n', ' ') + (sr.getErrors().size() > 1 ? ' (+' + (sr.getErrors().size() - 1) + ' more: ' + sr.getErrors()[1].getMessage().left(60) + ')' : '');
            if (sr.isSuccess()) {
                ok++;
            }
            byMessage.put(outcome.left(120), (byMessage.get(outcome.left(120)) ?? 0) + 1);
            if (results.size() <= 5) {
                perRow.add(rows[i].Name + ' -> ' + outcome);
            }
        }
        r.put(c, new Map<String, Object>{ 'saved' => ok, 'failed' => results.size() - ok, 'outcomes' => results.size() <= 5 ? (Object) perRow : (Object) byMessage, 'logCalls' => StressLogger.logCalls - logBefore });
    } catch (Exception e) {
        r.put(c + ' exception', e.getTypeName() + ': ' + e.getMessage().left(300));
    }
    Database.rollback(sp);
}
StressLegacy.active = false;
StressRegistry.clear();
StressProbe.emit('c1d-coe-and-legacy', r);
