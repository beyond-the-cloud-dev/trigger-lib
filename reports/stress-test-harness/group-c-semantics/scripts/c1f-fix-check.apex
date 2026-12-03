Map<String, Object> r = new Map<String, Object>();
List<Object> rules = StressRegistry.family('StressRuleVals', 'X', 100);
for (String c : new List<String>{ 'TWO_RULES_one_row_of_200', 'MISSING_ERROR_still_caught', 'LEGACY_plus_lib' }) {
    Savepoint sp = Database.setSavepoint();
    Map<String, Object> out = new Map<String, Object>();
    try {
        StressRegistry.clear();
        StressLegacy.active = c.startsWith('LEGACY');
        StressConfig.validatorMode = 'RECORD_DIFF';
        List<StressNode__c> rows = new List<StressNode__c>();
        for (Integer i = 0; i < 200; i++) {
            rows.add(new StressNode__c(Name = 'r' + i));
        }
        if (c.startsWith('TWO')) {
            rows[17].Trail__c = ';X005;X042;';
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, rules);
        } else if (c.startsWith('MISSING')) {
            rows[17].Status__c = 'PROBE';
            StressConfig.knobs.put('probeErrors', new List<String>());
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, new List<Object>{ StressErrorProbeValidator.class });
        } else {
            rows[17].Status__c = 'INVALID';
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, new List<Object>{ StressVals.V001.class });
        }
        List<Database.SaveResult> results = Database.insert(rows, false);
        Integer ok = 0;
        Set<String> messages = new Set<String>();
        for (Database.SaveResult sr : results) {
            if (sr.isSuccess()) {
                ok++;
            } else {
                messages.add(sr.getErrors()[0].getMessage().left(160).replace('\n', ' ') + ' [errors on row: ' + sr.getErrors().size() + ']');
            }
        }
        out.put('saved', ok);
        out.put('failed', results.size() - ok);
        out.put('messages', messages);
    } catch (Exception e) {
        out.put('exception', e.getTypeName() + ': ' + e.getMessage().left(300));
    }
    Database.rollback(sp);
    r.put(c, out);
}
StressLegacy.active = false;
StressRegistry.clear();
StressProbe.emit('c1f-fix-check', r);
