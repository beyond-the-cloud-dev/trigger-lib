---
description: Tutorial that wires a Contact trigger and orchestrator, adds a before insert Populator and Validator, tries them in anonymous Apex, and unit-tests them without DML.
---

# Your First Handler

In this tutorial you lowercase Contact emails and reject impossible birthdates on insert, then test both without DML. First, [install Trigger Lib](/1.1.0/installation) in a scratch org or sandbox.

## 1. Add the Trigger {#trigger}

Each object gets one trigger with a one-line body:

```trigger [ContactTrigger.trigger]
trigger ContactTrigger on Contact(before insert, after insert, before update, after update, before delete, after delete, after undelete) {
    TriggerOrchestrator.run(new ContactTriggerOrchestrator());
}
```

List all seven events now. A context the orchestrator does not implement does nothing, so you can add handlers later without touching the trigger.

## 2. Add the Orchestrator {#orchestrator}

The orchestrator lists the handlers of each context in run order. For before insert, implement `TriggerOrchestrator.BeforeInsert` and return the handlers from `beforeInsertHandlers()`:

```apex
public with sharing class ContactTriggerOrchestrator implements TriggerOrchestrator.BeforeInsert {
    public List<BeforeInsert.Handler> beforeInsertHandlers() {
        return new List<BeforeInsert.Handler>{ new ContactEmailNormalizationPopulator(), new ContactBirthdateValidator() };
    }
}
```

List Populators before Validators, so the Validators check the values the Populators set.

## 3. Write a Populator {#populator}

A Populator changes the record being saved. Its predicate picks the records, and its action changes them:

```cls [ContactEmailNormalizationPopulator.cls]
public with sharing class ContactEmailNormalizationPopulator implements BeforeInsert.Populator {
    public Boolean populateOnBeforeInsertWhen(TriggerTypes.InsertRecord record) {
        return record.isNotBlank(Contact.Email);
    }

    public void populateOnBeforeInsert(TriggerTypes.InsertRecord record) {
        Contact newContact = (Contact) record.getNewSObject();

        record.put(Contact.Email, newContact.Email.trim().toLowerCase());
    }
}
```

- `populateOnBeforeInsertWhen` runs for each record. When it returns true, `populateOnBeforeInsert` runs for that record.
- `record.put(field, value)` sets the field on the row being saved. No DML is needed.

## 4. Write a Validator {#validator}

A Validator rejects records. Its predicate finds the invalid records, and its error method attaches the error:

```cls [ContactBirthdateValidator.cls]
public with sharing class ContactBirthdateValidator implements BeforeInsert.Validator {
    public Boolean addErrorOnBeforeInsertWhen(TriggerTypes.InsertRecord record) {
        if (record.isNull(Contact.Birthdate)) {
            return false;
        }

        return record.greaterThan(Contact.Birthdate, Date.today()) || record.lessThan(Contact.Birthdate, Date.today().addYears(-120));
    }

    public void addErrorOnBeforeInsert(TriggerTypes.RejectableInsertRecord record) {
        record.addError(Contact.Birthdate, 'Birthdate must be in the past and less than 120 years ago. Check the year.');
    }
}
```

- `record.addError(message)` attaches a record error. `record.addError(field, message)` attaches it to a field.
- When the predicate returns true, `addErrorOnBeforeInsert` must attach an error. Otherwise the library throws and the save fails.

## 5. Try It {#try-it}

Run this in anonymous Apex:

```apex
Contact jane = new Contact(LastName = 'Doe', Email = 'Jane.Doe@Example.COM');
insert jane;
System.debug([SELECT Email FROM Contact WHERE Id = :jane.Id].Email);
```

The log shows `jane.doe@example.com`. Now insert a contact born tomorrow:

```apex
insert new Contact(LastName = 'Roe', Email = 'rick.roe@example.com', Birthdate = Date.today().addDays(1));
```

The insert fails with a `DmlException` that carries the Validator's message.

## 6. Test It {#test}

Mock a before insert context with your rows, then run the handler in it with `TriggerOrchestrator.runTestFor`: no trigger, no DML. The handler changes the rows you passed, so assert on them.

::: code-group

```apex [ContactEmailNormalizationPopulatorTest.cls]
@IsTest
private class ContactEmailNormalizationPopulatorTest {
    @IsTest
    static void populateOnBeforeInsertWithMixedCaseEmail() {
        // Setup
        Contact newContact = new Contact(LastName = 'Doe', Email = 'Jane.Doe@Example.COM');

        TriggerOrchestrator.mock().beforeInsertFor(ContactEmailNormalizationPopulator.class).with(newContact);

        // Test
        TriggerOrchestrator.runTestFor(new ContactEmailNormalizationPopulator());

        // Verify
        Assert.areEqual('jane.doe@example.com', newContact.Email, 'The email should be lowercase.');
    }
}
```

```apex [ContactBirthdateValidatorTest.cls]
@IsTest
private class ContactBirthdateValidatorTest {
    @IsTest
    static void addErrorOnBeforeInsertOnBirthdate() {
        // Setup
        Contact newContact = new Contact(LastName = 'Doe', Birthdate = Date.today().addDays(1));

        TriggerOrchestrator.mock().beforeInsertFor(ContactBirthdateValidator.class).with(newContact);

        // Test
        TriggerOrchestrator.runTestFor(new ContactBirthdateValidator());

        // Verify
        Assert.areEqual(new List<String>{ 'Birthdate' }, newContact.getErrors()[0].getFields(), 'The error should be on Birthdate.');
    }
}
```

:::

The predicate runs too, so a row it rejects stays unchanged. More in [Testing](/1.1.0/guide/testing).

## Next Steps {#next-steps}

- Read Account fields from the contact: [BeforeInsert.ParentQuery](/1.1.0/before-insert/add-ons/parent-query).
- Change other records after the save: [AfterInsert.Writer](/1.1.0/after-insert/writer).
