Map<String, Object> r = new Map<String, Object>();
List<Object> rules = StressRegistry.family('StressRuleVals', 'X', 100);
StressConfig.validatorMode = 'RECORD_DIFF';
List<String> cases = new List<String>{ 'INSERT_200_one_row_1_rule', 'INSERT_200_one_row_2_rules', 'INSERT_400_one_row_2_rules_in_chunk1', 'UPDATE_200_one_row_2_rules', 'DELETE_200_one_row_2_rules' };
for (String c : cases) {
    Savepoint sp = Database.setSavepoint();
    try {
        StressRegistry.clear();
        Integer size = c.contains('400') ? 400 : 200;
        String badTrail = c.contains('1_rule') ? ';X005;' : ';X005;X042;';
        List<StressNode__c> rows = new List<StressNode__c>();
        for (Integer i = 0; i < size; i++) {
            rows.add(new StressNode__c(Name = 'r' + i));
        }
        Integer badIndex = 17;
        List<Object> results;
        Map<String, Object> before;
        if (c.startsWith('INSERT')) {
            rows[badIndex].Trail__c = badTrail;
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, rules);
            before = StressProbe.limitsNow();
            results = Database.insert(rows, false);
        } else if (c.startsWith('UPDATE')) {
            insert rows;
            List<StressNode__c> changes = new List<StressNode__c>();
            for (StressNode__c row : rows) {
                changes.add(new StressNode__c(Id = row.Id, Value__c = 1));
            }
            changes[badIndex].Trail__c = badTrail;
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_UPDATE, rules);
            before = StressProbe.limitsNow();
            results = Database.update(changes, false);
        } else {
            rows[badIndex].Trail__c = badTrail;
            insert rows;
            StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_DELETE, rules);
            before = StressProbe.limitsNow();
            results = Database.delete(rows, false);
        }
        Map<String, Object> delta = StressProbe.diff(before, StressProbe.limitsNow());
        Integer ok = 0;
        Integer firstChunkFailed = 0;
        Integer secondChunkFailed = 0;
        Map<String, Integer> byCode = new Map<String, Integer>();
        Set<String> messages = new Set<String>();
        for (Integer i = 0; i < results.size(); i++) {
            Boolean success;
            List<Database.Error> errs;
            Object res = results[i];
            if (res instanceof Database.SaveResult) {
                success = ((Database.SaveResult) res).isSuccess();
                errs = ((Database.SaveResult) res).getErrors();
            } else {
                success = ((Database.DeleteResult) res).isSuccess();
                errs = ((Database.DeleteResult) res).getErrors();
            }
            if (success) {
                ok++;
                continue;
            }
            if (i < 200) {
                firstChunkFailed++;
            } else {
                secondChunkFailed++;
            }
            String code = String.valueOf(errs[0].getStatusCode());
            byCode.put(code, (byCode.get(code) ?? 0) + 1);
            messages.add(errs[0].getMessage().left(170).replace('\n', ' '));
        }
        Map<String, Object> out = new Map<String, Object>{ 'saved' => ok, 'failed' => results.size() - ok, 'failedInChunk1' => firstChunkFailed, 'failedInChunk2' => secondChunkFailed, 'failedByCode' => byCode, 'distinctMessages' => messages, 'triggerRuns' => StressProbe.runsByKey.clone(), 'delta' => delta };
        r.put(c, out);
        StressProbe.note(c + ' ' + JSON.serialize(out));
        StressProbe.runsByKey.clear();
    } catch (Exception e) {
        r.put(c + ' exception', e.getTypeName() + ': ' + e.getMessage().left(300));
    }
    Database.rollback(sp);
}
StressRegistry.clear();
StressProbe.emit('c1c-blast-radius', r);
