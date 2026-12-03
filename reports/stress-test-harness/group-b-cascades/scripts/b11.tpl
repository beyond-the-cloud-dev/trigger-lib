Map<String, Object> r = new Map<String, Object>();
Integer accountCount = __N__;
StressRegistry.register(Account.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressAccountChainWriter.class });
StressRegistry.register(Contact.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressContactChainWriter.class });
StressRegistry.register(Opportunity.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressOpportunityChainWriter.class });
StressRegistry.register(Case.SObjectType, System.TriggerOperation.AFTER_INSERT, new List<Object>{ StressCaseChainWriter.class });
StressProbe.debugRuns = true;
Savepoint sp = Database.setSavepoint();
try {
    List<Account> accounts = new List<Account>();
    for (Integer i = 0; i < accountCount; i++) {
        accounts.add(new Account(Name = 'CHAIN ' + i));
    }
    Map<String, Object> before = StressProbe.limitsNow();
    insert accounts;
    r.put('delta', StressProbe.diff(before, StressProbe.limitsNow()));
    r.put('created', new Map<String, Object>{
        'contacts' => [SELECT COUNT() FROM Contact WHERE LastName = 'CHAIN'],
        'opportunities' => [SELECT COUNT() FROM Opportunity WHERE Name = 'CHAIN'],
        'cases' => [SELECT COUNT() FROM Case WHERE Subject = 'CHAIN'],
        'tasks' => [SELECT COUNT() FROM Task WHERE Subject = 'CHAIN']
    });
} catch (Exception e) {
    r.put('exception', e.getTypeName() + ': ' + e.getMessage().left(600));
}
Database.rollback(sp);
StressProbe.emit('b11-chain-' + accountCount, r);
