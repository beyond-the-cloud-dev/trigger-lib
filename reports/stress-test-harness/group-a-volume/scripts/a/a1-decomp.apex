Map<String, Object> r = new Map<String, Object>();
Integer n = 50;
List<StressNode__c> rows = new List<StressNode__c>();
for (Integer i = 0; i < 200; i++) {
    rows.add(new StressNode__c(Name = 'x' + i, Value__c = 1));
}
List<StressNode__c> olds = new List<StressNode__c>();
for (Integer i = 0; i < 200; i++) {
    olds.add(new StressNode__c(Name = 'x' + i, Value__c = 0));
}
List<BeforeInsert.Populator> pops = new List<BeforeInsert.Populator>();
List<BeforeUpdate.Populator> upops = new List<BeforeUpdate.Populator>();
for (Object t : StressRegistry.family('StressPops', 'P', n)) {
    Object handler = ((System.Type) t).newInstance();
    pops.add((BeforeInsert.Populator) handler);
    upops.add((BeforeUpdate.Populator) handler);
}
Integer c0;

for (Integer pass = 0; pass < 2; pass++) {
    c0 = Limits.getCpuTime();
    for (Integer h = 0; h < n; h++) {
        for (StressNode__c row : rows) {
            if (row.Name != null) {
                row.Counter__c = (row.Counter__c ?? 0) + 1;
            }
        }
    }
    r.put(pass + ':a plain field access', Limits.getCpuTime() - c0);

    List<TriggerTypes.TriggerRecord> trs = TriggerTypes.toTriggerRecords(rows, null);
    c0 = Limits.getCpuTime();
    for (Integer h = 0; h < n; h++) {
        for (TriggerTypes.TriggerRecord tr : trs) {
            if (tr.isNotNull(StressNode__c.Name)) {
                tr.put(StressNode__c.Counter__c, ((Decimal) tr.get(StressNode__c.Counter__c) ?? 0) + 1);
            }
        }
    }
    r.put(pass + ':b TriggerRecord API inline', Limits.getCpuTime() - c0);

    c0 = Limits.getCpuTime();
    for (BeforeInsert.Populator pop : pops) {
        for (TriggerTypes.TriggerRecord tr : trs) {
            if (pop.populateOnBeforeInsertWhen(tr)) {
                pop.populateOnBeforeInsert(tr);
            }
        }
    }
    r.put(pass + ':c handler methods direct', Limits.getCpuTime() - c0);

    Map<String, TriggerTypes.RelatedRecords> related = new Map<String, TriggerTypes.RelatedRecords>();
    c0 = Limits.getCpuTime();
    for (BeforeInsert.Populator pop : pops) {
        for (TriggerTypes.TriggerRecord tr : trs) {
            tr.setRelated(related);
            tr.setRelatedLoader(null);
        }
        List<TriggerTypes.TriggerRecord> qualified = new List<TriggerTypes.TriggerRecord>();
        for (TriggerTypes.TriggerRecord tr : trs) {
            if (pop.populateOnBeforeInsertWhen(tr)) {
                qualified.add(tr);
                pop.populateOnBeforeInsert(tr);
            }
        }
    }
    r.put(pass + ':d c + attachTo loop + qualified list', Limits.getCpuTime() - c0);

    List<TriggerTypes.TriggerRecord> utrs = TriggerTypes.toTriggerRecords(rows, olds);
    c0 = Limits.getCpuTime();
    for (BeforeUpdate.Populator pop : upops) {
        for (TriggerTypes.TriggerRecord tr : utrs) {
            if (pop.populateOnBeforeUpdateWhen(tr)) {
                pop.populateOnBeforeUpdate(tr);
            }
        }
    }
    r.put(pass + ':e update handler methods direct (isChanged)', Limits.getCpuTime() - c0);

    Map<Id, Integer> counts = new Map<Id, Integer>();
    for (StressNode__c row : rows) {
        row.Id = null;
    }
    c0 = Limits.getCpuTime();
    for (Integer h = 0; h < n; h++) {
        for (TriggerTypes.TriggerRecord tr : utrs) {
            Id key = tr.getId();
            Boolean depth = (counts.get(key) ?? 0) >= 3;
            counts.put(key, (counts.get(key) ?? 0) + 1);
        }
    }
    r.put(pass + ':f recursion map get/get/put per record (null ids)', Limits.getCpuTime() - c0);

    c0 = Limits.getCpuTime();
    for (Integer h = 0; h < n * 200; h++) {
        String s = StressConfig.populatorMode;
        Boolean b = s != 'NOOP' && s == 'TRAIL';
    }
    r.put(pass + ':g harness mode checks only', Limits.getCpuTime() - c0);
}
r.put('handlerRecords', n * 200);
StressProbe.emit('a1-decomp', r);
