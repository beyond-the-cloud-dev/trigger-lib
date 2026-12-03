Map<String, Object> r = new Map<String, Object>();
List<String> jobs = new List<String>();
for (AsyncApexJob job : [SELECT Id, Status, JobType, CreatedDate, CompletedDate FROM AsyncApexJob WHERE ApexClass.Name = 'StressNoopJob' ORDER BY CreatedDate]) {
    jobs.add(job.JobType + ' ' + job.Status + ' created ' + job.CreatedDate.formatGmt('HH:mm:ss') + ' completed ' + (job.CompletedDate == null ? 'n/a' : job.CompletedDate.formatGmt('HH:mm:ss')));
}
r.put('StressNoopJob jobs', jobs);
List<String> masters = new List<String>();
for (StressMaster__c m : [SELECT Name, CreatedDate, CreatedBy.Name FROM StressMaster__c WHERE Name LIKE 'event dispatch of%' ORDER BY CreatedDate]) {
    masters.add(m.Name + ' @' + m.CreatedDate.formatGmt('HH:mm:ss') + ' by ' + m.CreatedBy.Name);
}
r.put('event-created masters', masters);
r.put('C5A nodes committed', [SELECT COUNT() FROM StressNode__c WHERE Name LIKE 'C5A-%']);
r.put('C5B nodes committed', [SELECT COUNT() FROM StressNode__c WHERE Name LIKE 'C5B-%']);
StressProbe.emit('c5-check', r);
