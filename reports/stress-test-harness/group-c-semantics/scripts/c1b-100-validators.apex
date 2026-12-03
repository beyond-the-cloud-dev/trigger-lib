Map<String, Object> r = new Map<String, Object>();
List<Object> rules = StressRegistry.family('StressRuleVals', 'X', 100);
List<String> cases = new List<String>{ 'NONE', 'ONE_RULE', 'TWO_RULES', 'TWO_RULES_FIELD_OWN' };
for (String c : cases) {
    Savepoint sp = Database.setSavepoint();
    try {
        StressConfig.validatorMode = c == 'TWO_RULES_FIELD_OWN' ? 'FIELD_OWN' : 'RECORD_DIFF';
        StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, rules);
        List<StressNode__c> rows = new List<StressNode__c>();
        for (Integer i = 0; i < 200; i++) {
            String a = 'X' + String.valueOf(Math.mod(i, 100) + 1).leftPad(3, '0');
            String b = 'X' + String.valueOf(Math.mod(i + 37, 100) + 1).leftPad(3, '0');
            String trail = c == 'NONE' ? null : (c == 'ONE_RULE' ? ';' + a + ';' : ';' + a + ';' + b + ';');
            rows.add(new StressNode__c(Name = 'r' + i, Trail__c = trail));
        }
        Map<String, Object> before = StressProbe.limitsNow();
        List<Database.SaveResult> results = Database.insert(rows, false);
        Map<String, Object> delta = StressProbe.diff(before, StressProbe.limitsNow());
        Integer ok = 0;
        Map<String, Integer> byMessage = new Map<String, Integer>();
        List<String> samples = new List<String>();
        for (Database.SaveResult sr : results) {
            if (sr.isSuccess()) {
                ok++;
                continue;
            }
            Database.Error e = sr.getErrors()[0];
            String key = e.getStatusCode() + ': ' + e.getMessage().left(140).replace('\n', ' ');
            byMessage.put(key.left(60), (byMessage.get(key.left(60)) ?? 0) + 1);
            if (samples.size() < 2) {
                samples.add(key + ' | errorsOnRow=' + sr.getErrors().size() + ' | fields=' + e.getFields());
            }
        }
        Map<String, Object> out = new Map<String, Object>{ 'saved' => ok, 'failed' => results.size() - ok, 'failedByMessagePrefix' => byMessage, 'samples' => samples, 'delta' => delta };
        r.put(c, out);
        StressProbe.note(c + ' ' + JSON.serialize(out));
    } catch (Exception e) {
        r.put(c + ' exception', e.getTypeName() + ': ' + e.getMessage().left(300));
    }
    Database.rollback(sp);
}
StressRegistry.clear();
StressProbe.emit('c1b-100-validators', r);
