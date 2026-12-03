Map<String, Object> r = new Map<String, Object>();
List<StressNode__c> news = new List<StressNode__c>();
List<StressNode__c> olds = new List<StressNode__c>();
for (Integer i = 0; i < 2000; i++) {
    news.add(new StressNode__c(Name = 'n' + i, Value__c = 1));
    olds.add(new StressNode__c(Name = 'n' + i, Value__c = 0));
}
Map<String, TriggerTypes.RelatedRecords> related = new Map<String, TriggerTypes.RelatedRecords>();
for (Integer pass = 0; pass < 2; pass++) {
    Integer c0 = Limits.getCpuTime();
    List<TriggerTypes.TriggerRecord> wrappers = TriggerTypes.toTriggerRecords(news, olds);
    r.put(pass + ' toTriggerRecords 2000 rows ms', Limits.getCpuTime() - c0);
    c0 = Limits.getCpuTime();
    for (TriggerTypes.TriggerRecord wrapper : wrappers) {
        wrapper.setParentLoader(null);
    }
    r.put(pass + ' setParentLoader loop 2000 ms', Limits.getCpuTime() - c0);
    c0 = Limits.getCpuTime();
    for (TriggerTypes.TriggerRecord wrapper : wrappers) {
        wrapper.setRelated(related);
        wrapper.setRelatedLoader(null);
    }
    r.put(pass + ' attachTo-equivalent loop 2000 ms (per handler)', Limits.getCpuTime() - c0);
}
StressProbe.emit('a8-activation', r);
