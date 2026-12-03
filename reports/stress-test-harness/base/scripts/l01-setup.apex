List<Lead> leads = new List<Lead>();
leads.add(new Lead(LastName = 'Both', Company = 'ASYNC-1', Description = 'async-probe', Title = 'audit'));
leads.add(new Lead(LastName = 'One', Company = 'ASYNC-1B', Description = 'async-probe'));
for (Integer i = 0; i < 400; i++) {
    leads.add(new Lead(LastName = 'Bulk' + i, Company = 'ASYNC-400', Description = 'async-probe'));
}
insert leads;
Map<String, Object> r = new Map<String, Object>{ 'inserted' => leads.size() };
Savepoint sp = Database.setSavepoint();
Lead both = [SELECT Id FROM Lead WHERE Company = 'ASYNC-1' LIMIT 1];
both.Rating = 'Warm';
update both;
r.put('sync update, two dispatchers: queueables enqueued', Limits.getQueueableJobs());
r.put('sync limit', Limits.getLimitQueueableJobs());
Database.rollback(sp);
StressProbe.emit('l01-setup', r);
