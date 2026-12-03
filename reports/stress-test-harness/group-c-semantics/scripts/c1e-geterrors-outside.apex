Map<String, Object> r = new Map<String, Object>();
StressNode__c n = new StressNode__c(Name = 'x');
List<String> trace = new List<String>();
n.addError('record A');
trace.add('after record A: ' + n.getErrors().size());
n.addError('record B');
trace.add('after record B: ' + n.getErrors().size());
n.addError('record A');
trace.add('after record A again: ' + n.getErrors().size());
n.addError(StressNode__c.Note__c, 'note X');
trace.add('after Note X: ' + n.getErrors().size());
n.addError(StressNode__c.Note__c, 'note Y');
trace.add('after Note Y: ' + n.getErrors().size());
n.addError(StressNode__c.Status__c, 'status Z');
trace.add('after Status Z: ' + n.getErrors().size());
n.Note__c.addError('note W via field token');
trace.add('after Note W: ' + n.getErrors().size());
List<String> msgs = new List<String>();
for (Database.Error e : n.getErrors()) {
    msgs.add(e.getStatusCode() + '|' + e.getFields() + '|' + e.getMessage());
}
r.put('trace', trace);
r.put('errors', msgs);
r.put('hasErrors', n.hasErrors());
StressProbe.emit('c1e-geterrors-outside', r);
