Map<String, Object> r = new Map<String, Object>();
Id contactId = Id.valueOf('003000000000001');
try {
    Contact target = new Contact(LastName = 'A');
    target.put('Account', new Account(Name = 'x'));
    r.put('SObject.put(relationshipName, SObject)', 'works');
} catch (Exception e) {
    r.put('SObject.put(relationshipName, SObject)', e.getTypeName() + ': ' + e.getMessage());
}
try {
    DML.Committable unit = new DML().combineOnDuplicate();
    unit.toUpdate(new Contact(Id = contactId, LastName = 'A'));
    unit.toUpdate(new Contact(Id = contactId, Account = new Account(Name = 'x')));
    r.put('combineOnDuplicate with a relationship value', 'registered');
} catch (Exception e) {
    r.put('combineOnDuplicate with a relationship value', e.getTypeName() + ': ' + e.getMessage());
}
try {
    DML.Committable unit = new DML().combineOnDuplicate();
    unit.toUpdate(new Contact(Id = contactId, Account = new Account(Name = 'x')));
    unit.toUpdate(new Contact(Id = contactId, LastName = 'B'));
    r.put('combineOnDuplicate after a relationship value', 'registered');
} catch (Exception e) {
    r.put('combineOnDuplicate after a relationship value', e.getTypeName() + ': ' + e.getMessage());
}
StressProbe.emit('r0-relationship-values', r);
