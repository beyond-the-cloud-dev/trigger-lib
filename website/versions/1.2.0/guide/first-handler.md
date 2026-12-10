---
description: Tutorial that wires a Contact trigger, registers its handlers in custom metadata, adds a before insert Populator and Validator, tries them in anonymous Apex, and unit-tests them without DML.
---

# Your First Handler

In this tutorial you lowercase Contact emails and reject impossible birthdates on insert, then test both without DML. First, [install Trigger Lib](/1.2.0/installation) in a scratch org or sandbox.

## 1. Add the Trigger {#trigger}

Each object gets one trigger with a one-line body:

```trigger [ContactTrigger.trigger]
trigger ContactTrigger on Contact(before insert, after insert, before update, after update, before delete, after delete, after undelete) {
    TriggerOrchestrator.runFromMetadata();
}
```

List all seven events now. A context without handler records does nothing, so you can add handlers later without touching the trigger.

## 2. Register the Handlers {#register}

Custom metadata records tell the trigger what to run: one `TriggerObject__mdt` record for Contact, and one `TriggerHandler__mdt` record per handler, with its context and run order. Create them in Setup under **Custom Metadata Types → Manage Records**, or deploy these files from `force-app/main/default/customMetadata/`:

::: code-group

```xml [TriggerObject.Contact.md-meta.xml]
<?xml version="1.0" encoding="UTF-8"?>
<CustomMetadata xmlns="http://soap.sforce.com/2006/04/metadata" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
    <label>Contact</label>
    <protected>false</protected>
    <values>
        <field>ObjectAPIName__c</field>
        <value xsi:type="xsd:string">Contact</value>
    </values>
</CustomMetadata>
```

```xml [TriggerHandler.ContactEmailNormalization_BeforeInsert.md-meta.xml]
<?xml version="1.0" encoding="UTF-8"?>
<CustomMetadata xmlns="http://soap.sforce.com/2006/04/metadata" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
    <label>ContactEmailNormalization Before Insert</label>
    <protected>false</protected>
    <values>
        <field>ApexClassName__c</field>
        <value xsi:type="xsd:string">ContactEmailNormalizationPopulator</value>
    </values>
    <values>
        <field>BeforeInsert__c</field>
        <value xsi:type="xsd:string">Contact</value>
    </values>
    <values>
        <field>Order__c</field>
        <value xsi:type="xsd:double">10</value>
    </values>
</CustomMetadata>
```

```xml [TriggerHandler.ContactBirthdateValidator_BeforeInsert.md-meta.xml]
<?xml version="1.0" encoding="UTF-8"?>
<CustomMetadata xmlns="http://soap.sforce.com/2006/04/metadata" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
    <label>ContactBirthdateValidator Before Insert</label>
    <protected>false</protected>
    <values>
        <field>ApexClassName__c</field>
        <value xsi:type="xsd:string">ContactBirthdateValidator</value>
    </values>
    <values>
        <field>BeforeInsert__c</field>
        <value xsi:type="xsd:string">Contact</value>
    </values>
    <values>
        <field>Order__c</field>
        <value xsi:type="xsd:double">20</value>
    </values>
</CustomMetadata>
```

:::

- `BeforeInsert__c` names the Contact record and runs the class in before insert.
- `Order__c` is the run order, lowest first. Give Populators a lower `Order__c` than Validators, so the Validators check the values the Populators set.
- A record name has at most 40 characters, so `ContactEmailNormalization_BeforeInsert` leaves `Populator` out of the class name.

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

The predicate runs too, so a row it rejects stays unchanged. More in [Testing](/1.2.0/guide/testing).

## Next Steps {#next-steps}

- Read Account fields from the contact: [BeforeInsert.ParentQuery](/1.2.0/before-insert/add-ons/parent-query).
- Change other records after the save: [AfterInsert.Writer](/1.2.0/after-insert/writer).
