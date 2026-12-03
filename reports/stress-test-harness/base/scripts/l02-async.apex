Map<String, Object> r = new Map<String, Object>();
r.put('job one lead two dispatchers', System.enqueueJob(new LeadAsyncUpdateJob('ASYNC-1', 'Hot')));
r.put('job one lead one dispatcher', System.enqueueJob(new LeadAsyncUpdateJob('ASYNC-1B', 'Hot')));
r.put('job 400 leads one dispatcher', System.enqueueJob(new LeadAsyncUpdateJob('ASYNC-400', 'Hot')));
r.put('batch 400 scope 400', Database.executeBatch(new LeadAsyncUpdateBatch('ASYNC-400', 'Cold'), 400));
StressProbe.emit('l02-async', r);
